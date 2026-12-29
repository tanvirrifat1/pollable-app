import 'package:davebarzz/services/http_json_body.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:davebarzz/presentation/home/binding/other_profile_binding.dart';
import 'package:davebarzz/presentation/home/other_profile_view.dart';
import 'package:davebarzz/presentation/home/poll_demographics_ui.dart';
import 'package:davebarzz/presentation/home/poll_options_bottom_sheet.dart';
import 'package:davebarzz/presentation/home/reactors_bottom_sheet.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../config/api_constants.dart';
import '../../config/colors.dart';
import '../../config/context_extension.dart';
import '../../gen/assets.gen.dart';
import '../../services/secure_storage_service.dart';
import '../common_widgets/anonymous_avatar_helper.dart';
import '../common_widgets/bottom_nav_controller.dart';
import '../common_widgets/poll_sync_controller.dart';
import '../common_widgets/user_social_action_helper.dart';
import '../create_poll/binding/create_poll_binding.dart';
import '../create_poll/controller/create_poll_controller.dart';
import '../create_poll/create_image_per_option_poll_screen.dart';
import '../create_poll/create_single_image_poll_screen.dart';
import '../create_poll/create_text_only_poll_screen.dart';
import '../profile_section/controller/profile_controller.dart';
import 'comments_bottom_sheet.dart';
import 'home.dart';
import 'vote_option_voters_view.dart';
import '../../services/poll_actions_api.dart';
import 'package:davebarzz/services/poll_share_tracker.dart';

class HashtagPollsView extends StatefulWidget {
  final String hashtag;
  final List<PollFeedItem> allPolls;
  final String initialQuery;

  const HashtagPollsView({
    super.key,
    required this.hashtag,
    required this.allPolls,
    required this.initialQuery,
  });

  @override
  State<HashtagPollsView> createState() => _HashtagPollsViewState();
}

class _HashtagPollsViewState extends State<HashtagPollsView> {
  final List<PollFeedItem> _filteredPolls = [];
  final TextEditingController _searchController = TextEditingController();
  final SecureStorageService _secureStorageService = SecureStorageService();
  late final ProfileController profileController;

  final PollSyncController pollSyncController = Get.find();

  final StreamController<int> _commentRefreshController =
  StreamController<int>.broadcast();

  final StreamController<int> _voteRefreshController =
  StreamController<int>.broadcast();

  final Set<String> _openingVoterListOptionIds = <String>{};

  WebSocket? _socket;
  StreamSubscription? _socketSubscription;
  Timer? _debounce;

  bool _isConnecting = false;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = false;
  String? _errorMessage;

  int _offset = 0;
  final int _limit = 20;
  String _currentQuery = '';

  final Set<int> _votingPollIds = <int>{};
  final Set<int> _reactingPollIds = <int>{};

  @override
  void initState() {
    super.initState();
    profileController = Get.find<ProfileController>();
    _currentQuery = widget.initialQuery.trim();
    _searchController.text = _currentQuery;
    _connectWebSocket();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _socketSubscription?.cancel();
    _socket?.close();
    _searchController.dispose();
    _commentRefreshController.close();
    _voteRefreshController.close();
    super.dispose();
  }

  Future<String?> _getToken() async {
    try {
      final dynamic token = await _secureStorageService.getAccessToken();
      if (token is String && token.isNotEmpty) {
        return token;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _connectWebSocket() async {
    if (_isConnecting) return;

    setState(() {
      _isConnecting = true;
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse(
        '${ApiConstants.baseWsUrl}/ws/polls/?token=$token',
      );

      _socket = await WebSocket.connect(uri.toString());

      _socketSubscription = _socket!.listen(
        _handleSocketMessage,
        onDone: _handleSocketDone,
        onError: (error) {
          if (!mounted) return;
          setState(() {
            _errorMessage = error.toString();
            _isLoading = false;
            _isLoadingMore = false;
            _isConnecting = false;
          });
        },
        cancelOnError: true,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
        _isLoadingMore = false;
        _isConnecting = false;
      });
    }
  }

  void _handleSocketDone() {
    if (!mounted) return;

    setState(() {
      _isConnecting = false;
    });
  }

  void _handleSocketMessage(dynamic event) {
    try {
      final Map<String, dynamic> jsonData = jsonDecode(event as String);
      final String type = jsonData['type']?.toString() ?? '';

      if (type == 'connection_established') {
        _requestSearch(offset: 0, reset: true);
        return;
      }

      if (type == 'search_results') {
        final data = jsonData['data'] as Map<String, dynamic>? ?? {};
        final polls = (data['polls'] as List?) ?? [];
        final hasMore = data['has_more'] == true;
        final nextOffset = _toInt(data['offset']) + _limit;

        final newItems = polls
            .whereType<Map<String, dynamic>>()
            .map((poll) => _mapPollToFeedItem(poll))
            .toList();

        if (!mounted) return;

        setState(() {
          if (_offset == 0) {
            _filteredPolls.clear();
          }

          for (final item in newItems) {
            final existingIndex =
            _filteredPolls.indexWhere((e) => e.id == item.id);

            if (existingIndex != -1) {
              _filteredPolls[existingIndex] = item;
            } else {
              _filteredPolls.add(item);
            }
          }

          _hasMore = hasMore;
          _offset = nextOffset;
          _isLoading = false;
          _isLoadingMore = false;
          _isConnecting = false;
        });

        for (final item in newItems) {
          unawaited(_loadTaggedPeopleForPoll(item));
        }

        return;
      }

      if (type == 'poll_interaction') {
        final int pollId = _toInt(jsonData['poll_id']);
        final String interactionType =
        (jsonData['interaction_type'] ?? '').toString();

        final data = (jsonData['data'] as Map<String, dynamic>?) ?? {};
        final pollJson = data['poll'] as Map<String, dynamic>?;

        if (pollJson == null) return;

        final updatedPoll = _mapPollToFeedItem(pollJson);

        if (!mounted) return;

        setState(() {
          final index = _filteredPolls.indexWhere((e) => e.id == pollId);

          if (index != -1) {
            final oldPoll = _filteredPolls[index];

            oldPoll.likes = updatedPoll.likes;
            oldPoll.comments = updatedPoll.comments;

// Do not overwrite current user's heart state from other users' WebSocket events.
            oldPoll.reactPeople = [];

            for (final newOption in updatedPoll.options) {
              final oldIndex =
              oldPoll.options.indexWhere((e) => e.id == newOption.id);

              if (oldIndex != -1) {
                oldPoll.options[oldIndex].votes = newOption.votes;
              }
            }

            pollSyncController.updatePoll(oldPoll);
          }
        });

        if (interactionType == 'comment') {
          _commentRefreshController.add(pollId);
        }

        if (interactionType == 'vote') {
          _voteRefreshController.add(pollId);
        }

        return;
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
        _isLoadingMore = false;
        _isConnecting = false;
      });
    }
  }

  void _requestSearch({
    required int offset,
    required bool reset,
  }) {
    if (_socket == null) return;

    final query = _searchController.text.trim();
    if (query.isEmpty) {
      setState(() {
        _filteredPolls.clear();
        _hasMore = false;
        _offset = 0;
        _isLoading = false;
        _isLoadingMore = false;
      });
      return;
    }

    if (reset) {
      _offset = 0;
      _hasMore = false;
      _currentQuery = query;
    }

    final message = jsonEncode({
      "action": "search_polls",
      "query": query,
      "limit": _limit,
      "offset": offset,
    });

    _socket!.add(message);
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;

      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      _requestSearch(offset: 0, reset: true);
    });
  }

  void _loadMoreIfNeeded() {
    if (!_hasMore || _isLoadingMore || _socket == null) return;

    setState(() {
      _isLoadingMore = true;
    });

    _requestSearch(offset: _offset, reset: false);
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  String _normalizeImageUrl(dynamic value) {
    final raw = (value ?? '').toString().trim();
    if (raw.isEmpty || raw == 'null') return '';

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }

    if (raw.startsWith('/')) {
      return '${ApiConstants.baseUrl}$raw';
    }

    return raw;
  }

  PollFeedItem _mapPollToFeedItem(Map<String, dynamic> json) {
    final String rawTitle = (json['title'] ?? '').toString().trim();
    final List<dynamic> tagsJson = (json['tags'] as List?) ?? [];
    final List<dynamic> optionsJson = (json['options'] as List?) ?? [];
    final Map<String, dynamic> myReaction =
        (json['my_reaction'] as Map<String, dynamic>?) ?? {};

    final userInfo = json['user_info'] as Map<String, dynamic>? ?? {};

    final String hashtag = _extractHashtag(rawTitle, tagsJson);
    final String question = _cleanQuestion(rawTitle);
    final String pollTypeRaw = (json['poll_type'] ?? '').toString();

    final String? headerImageUrl = _normalizeImageUrl(
      json['image_full_url'] ?? json['image'],
    );

    final String? profileImageUrl = _normalizeImageUrl(
      userInfo['profile_image'] ?? userInfo['full_image'] ?? userInfo['image'],
    );

    return PollFeedItem(
      id: _toInt(json['id']),
      allowComment: json['allow_comment'] == true,
      pollType: _mapPollType(
        pollTypeRaw: pollTypeRaw,
        imageFullUrl: headerImageUrl,
        optionsJson: optionsJson,
      ),
      isPollOfDay: false,
      userName: (userInfo['name'] ?? userInfo['username'] ?? 'Unknown User')
          .toString(),
      timeAgo: _timeAgo(
        DateTime.tryParse((json['created_at'] ?? '').toString()),
      ),
      question: question,
      hashtag: hashtag,
      headerImageUrl: pollTypeRaw == 'single_image' ? headerImageUrl : null,
      profileImageUrl: profileImageUrl,
      options: optionsJson
          .whereType<Map<String, dynamic>>()
          .map(
            (option) => PollOption(
          id: _toInt(option['id']),
          title: (option['title'] ?? '').toString(),
          imageUrl: _normalizeImageUrl(option['image']),
          votes: _toInt(option['vote_count']),
          isChosen:
          _toInt(myReaction['voted_option_id']) == _toInt(option['id']),
        ),
      )
          .toList(),
      likes: _toInt(json['react_count']),
      comments: _toInt(json['comment_count']),
      isVoted: myReaction['is_voted'] == true,
      isReacted: myReaction['is_reacted'] == true,
      isVoteCountNormalized: true,
      isBookmarked: myReaction['is_bookmarked'] == true,
      voteAnonymously: myReaction['voted_is_anonymous'] == true,
      votePeople: const [],
      reactPeople: const [],
      taggedPeople: const [],
      userId: _toInt(userInfo['id'] ?? json['user']),
      userHandle: '@${(userInfo['username'] ?? '').toString()}',
      isAnonymous: json['is_anonymous'] == true,
      isMyPoll: json['is_my_poll'] == true,
    );
  }

  PollType _mapPollType({
    required String pollTypeRaw,
    required String? imageFullUrl,
    required List<dynamic> optionsJson,
  }) {
    if (pollTypeRaw == 'text_only') {
      return PollType.text;
    }

    if (pollTypeRaw == 'multiple_images') {
      return PollType.image;
    }

    if (pollTypeRaw == 'single_image') {
      return PollType.imageText;
    }

    final bool hasOptionImages = optionsJson.any(
          (e) => e is Map<String, dynamic> && e['image'] != null,
    );

    if (hasOptionImages) return PollType.image;
    if (imageFullUrl != null && imageFullUrl.isNotEmpty) {
      return PollType.imageText;
    }

    return PollType.text;
  }

  String _extractHashtag(String title, List<dynamic> tagsJson) {
    final regexMatches = RegExp(r'#[\w_]+')
        .allMatches(title)
        .map((e) => e.group(0)!)
        .toList();

    if (regexMatches.isNotEmpty) {
      return regexMatches.join(' ');
    }

    final tags = tagsJson
        .whereType<Map<String, dynamic>>()
        .map((e) => (e['title'] ?? '').toString().trim())
        .where((e) => e.isNotEmpty)
        .map((e) => e.startsWith('#') ? e : '#$e')
        .toList();

    return tags.join(' ');
  }

  String _cleanQuestion(String title) {
    return title
        .replaceAll(RegExp(r'#[\w_]+'), '')
        .replaceAll('\n', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _timeAgo(DateTime? dateTime) {
    if (dateTime == null) return '';

    final now = DateTime.now().toUtc();
    final diff = now.difference(dateTime.toUtc());

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m Ago';
    if (diff.inHours < 24) return '${diff.inHours}h Ago';
    if (diff.inDays < 7) return '${diff.inDays}d Ago';
    return '${(diff.inDays / 7).floor()}w Ago';
  }

  Future<bool> _submitVote({
    required int pollId,
    required int optionId,
    required bool isAnonymous,
  }) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return false;

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/$pollId/vote/');
      final client = HttpClient();

      try {
        final request = await client.postUrl(uri);
        request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        writeJsonBody(request, jsonEncode({
          "option_id": optionId,
          "is_anonymous": isAnonymous,
        }));

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        if (response.statusCode >= 200 && response.statusCode < 300) {
          if (responseBody.isEmpty) return true;
          final decoded = jsonDecode(responseBody);
          return decoded is Map<String, dynamic> && decoded['success'] == true;
        }

        return false;
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return false;
    }
  }

  Future<List<TaggedPersonItem>> _getTaggedPeople({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/$pollId/tag-people/',
      );

      final client = HttpClient();

      try {
        final request = await client.getUrl(uri);
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        if (response.statusCode < 200 || response.statusCode >= 300) {
          return [];
        }

        if (responseBody.isEmpty) return [];

        final decoded = jsonDecode(responseBody);
        if (decoded is! Map<String, dynamic>) return [];

        final people = (decoded['data'] as List?) ?? [];

        return people
            .whereType<Map<String, dynamic>>()
            .map((person) => TaggedPersonItem(
          id: _toInt(person['id']),
          name: (person['name'] ?? '').toString(),
          username: (person['username'] ?? '').toString(),
          phone: (person['phone'] ?? '').toString(),
          profileImageUrl: _normalizeImageUrl(
            person['full_image'] ??
                person['profile_image'] ??
                person['image'],
          ),
          isFollowing: person['is_following'] == true,
          isPremium: person['is_premium'] == true,
        ))
            .toList();
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return [];
    }
  }

  Future<void> _loadTaggedPeopleForPoll(PollFeedItem poll) async {
    final taggedPeople = await _getTaggedPeople(pollId: poll.id);

    if (!mounted) return;

    final existingIndex = _filteredPolls.indexWhere((e) => e.id == poll.id);
    if (existingIndex == -1) return;

    setState(() {
      _filteredPolls[existingIndex].taggedPeople = taggedPeople;
    });
  }

  Future<List<VoterItem>> _getVotePeople({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/$pollId/vote-people/?page_size=1000',
      );

      final client = HttpClient();

      try {
        final request = await client.getUrl(uri);
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        if (response.statusCode < 200 || response.statusCode >= 300) {
          return [];
        }

        if (responseBody.isEmpty) return [];

        final decoded = jsonDecode(responseBody);
        if (decoded is! Map<String, dynamic>) return [];

        final data = decoded['data'] as Map<String, dynamic>? ?? {};
        final people = (data['people'] as List?) ?? [];

        return people
            .whereType<Map<String, dynamic>>()
            .map((person) => VoterItem(
          userId: _toInt(person['user_id']),
          optionId: _toInt(person['option_id']),
          optionTitle: (person['option_title'] ?? '').toString(),
          name: (person['name'] ?? '').toString(),
          username: '@${(person['username'] ?? '').toString()}',
          imageUrl: (person['image'] ?? '').toString(),
          isFollowing: person['is_following'] == true,
          isPremium: person['is_premium'] == true,
          votedAt: (person['voted_at'] ?? '').toString(),
        ))
            .toList();
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return [];
    }
  }

  Future<void> _openOptionVoters({
    required BuildContext context,
    required PollFeedItem poll,
    required PollOption option,
  }) async {
    final key = '${poll.id}_${option.id}';

    if (_openingVoterListOptionIds.contains(key)) return;
    _openingVoterListOptionIds.add(key);

    try {
      // ✅ Home screen behavior:
      // voted poll-er option tap korle always fresh voters fetch hobe
      final voters = await _getVotePeople(pollId: poll.id);

      if (!mounted) return;

      setState(() {
        poll.votePeople = voters;

        // ✅ Fresh voters response pele vote counts sync hobe.
        // Empty response hole existing count wipe kore 0 kora hobe na.
        if (voters.isNotEmpty) {
          final Map<int, int> countMap = <int, int>{};

          for (final voter in voters) {
            countMap[voter.optionId] = (countMap[voter.optionId] ?? 0) + 1;
          }

          for (final opt in poll.options) {
            opt.votes = countMap[opt.id] ?? 0;
          }
        }
      });

      final optionVoters =
      voters.where((voter) => voter.optionId == option.id).toList();

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VoteOptionVotersView(
            optionTitle: option.title,
            voters: optionVoters,
            pollId: poll.id,
            optionId: option.id,
            liveVoteStream: _voteRefreshController.stream,
            fetchVoters: _getVotePeople,
          ),
        ),
      );
    } finally {
      _openingVoterListOptionIds.remove(key);
    }
  }

  Future<bool> _submitReaction({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return false;

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/$pollId/react/');
      final client = HttpClient();

      try {
        final request = await client.postUrl(uri);
        request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        if (response.statusCode >= 200 && response.statusCode < 300) {
          if (responseBody.isEmpty) return true;
          final decoded = jsonDecode(responseBody);
          return decoded is Map<String, dynamic> && decoded['success'] == true;
        }

        return false;
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return false;
    }
  }

  Future<List<ReactorItem>> _getReactPeople({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return [];

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/$pollId/react-people/');
      final client = HttpClient();

      try {
        final request = await client.getUrl(uri);
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        if (response.statusCode < 200 || response.statusCode >= 300) {
          return [];
        }

        if (responseBody.isEmpty) return [];

        final decoded = jsonDecode(responseBody);
        if (decoded is! Map<String, dynamic>) return [];

        final data = decoded['data'] as Map<String, dynamic>? ?? {};
        final people = (data['people'] as List?) ?? [];

        return people
            .whereType<Map<String, dynamic>>()
            .map((person) => ReactorItem(
          userId: _toInt(person['user_id']),
          username: '@${(person['username'] ?? '').toString()}',
          name: (person['name'] ?? '').toString(),
          imageUrl: (person['image'] ?? '').toString(),
          isFollowing: person['is_following'] == true,
          isPremium: person['is_premium'] == true,
          reaction: (person['reaction'] ?? '').toString(),
          createdAt: (person['created_at'] ?? '').toString(),
        ))
            .toList();
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return [];
    }
  }

  Future<void> _openReactorsBottomSheet({
    required BuildContext context,
    required PollFeedItem poll,
  }) async {
    final reactors = await _getReactPeople(pollId: poll.id);

    if (!mounted) return;

    setState(() {
      poll.reactPeople = reactors;
      poll.likes = reactors.length;
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReactorsBottomSheet(
        reactors: reactors,
      ),
    );
  }

  Future<bool> _toggleBookmark({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return false;

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/$pollId/bookmark/');
      final client = HttpClient();

      try {
        final request = await client.postUrl(uri);
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        if (response.statusCode >= 200 && response.statusCode < 300) {
          if (responseBody.isEmpty) return true;
          final decoded = jsonDecode(responseBody);
          return decoded is Map<String, dynamic> && decoded['success'] == true;
        }

        return false;
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return false;
    }
  }


  Future<void> _sharePoll({
    required int pollId,
  }) async {
    PollShareTracker.record(pollId);
    final link = 'https://pollableapp.com/poll/$pollId';
    await Share.share(
      link,
      subject: 'Check out this poll',
    );
  }

  Future<void> _deletePollAndUpdate({
    required PollFeedItem item,
  }) async {
    final success = await _deletePoll(pollId: item.id);

    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to delete poll')),
      );
      return;
    }

    setState(() {
      _filteredPolls.removeWhere((e) => e.id == item.id);
    });

    try {
      Get.find<PollSyncController>().removePoll(item.id);
    } catch (_) {}

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Poll deleted successfully')),
    );
  }

  void _openEditPoll(PollFeedItem item) {
    CreatePollBinding().dependencies();

    final controller = Get.find<CreatePollController>();
    controller.resetForm();
    controller.startEditPoll(item: item);

    Widget screen;

    switch (item.pollType) {
      case PollType.text:
        screen = const CreateTextOnlyPollScreen();
        break;

      case PollType.imageText:
        screen = const CreateSingleImagePollScreen();
        break;

      case PollType.image:
        screen = const CreateImagePerOptionPollScreen();
        break;
    }

    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  Future<bool> _deletePoll({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/');
      final client = HttpClient();

      try {
        final request = await client.deleteUrl(uri);
        request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        writeJsonBody(request, jsonEncode({
          "poll_id": pollId,
        }));

        final response = await request.close();
        return response.statusCode == 204;
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return false;
    }
  }

  Future<void> _vote({
    required int pollIndex,
    required int optionIndex,
  }) async {
    if (pollIndex < 0 || pollIndex >= _filteredPolls.length) return;

    final poll = _filteredPolls[pollIndex];
    if (poll.isVoted) return;
    if (_votingPollIds.contains(poll.id)) return;
    if (optionIndex < 0 || optionIndex >= poll.options.length) return;

    final selectedOption = poll.options[optionIndex];

    setState(() {
      _votingPollIds.add(poll.id);
    });

    final success = await _submitVote(
      pollId: poll.id,
      optionId: selectedOption.id,
      isAnonymous: poll.voteAnonymously,
    );

    if (!mounted) return;

    if (!success) {
      setState(() {
        _votingPollIds.remove(poll.id);
      });
      return;
    }

    setState(() {
      poll.isVoted = true;

      for (final opt in poll.options) {
        opt.isChosen = opt.id == selectedOption.id;
      }

      selectedOption.votes += 1;
      _votingPollIds.remove(poll.id);
    });

    final voters = await _getVotePeople(pollId: poll.id);

    if (!mounted) return;

    setState(() {
      poll.votePeople = voters;

      // ✅ Vote dewar sathe sathe Home-er moto result UI show korbe.
      // Backend voters response thakle count normalize korbe.
      // Empty response hole selectedOption.votes += 1 optimistic count keep korbe.
      if (voters.isNotEmpty) {
        final Map<int, int> countMap = <int, int>{};

        for (final voter in voters) {
          countMap[voter.optionId] = (countMap[voter.optionId] ?? 0) + 1;
        }

        for (final opt in poll.options) {
          opt.votes = countMap[opt.id] ?? 0;
        }
      }
    });

    pollSyncController.updatePoll(poll);
    _voteRefreshController.add(poll.id);
  }

  Future<void> _toggleReaction({
    required int pollIndex,
  }) async {
    if (pollIndex < 0 || pollIndex >= _filteredPolls.length) return;

    final poll = _filteredPolls[pollIndex];
    if (_reactingPollIds.contains(poll.id)) return;

    setState(() {
      _reactingPollIds.add(poll.id);
    });

    // Count before the request: the polls WebSocket can push the new
    // server count while the request is in flight, so don't add on top of it.
    final likesBeforeReact = poll.likes;
    final success = await _submitReaction(
      pollId: poll.id,
    );

    if (!mounted) return;

    if (!success) {
      setState(() {
        _reactingPollIds.remove(poll.id);
      });
      return;
    }

    setState(() {
      final wasReacted = poll.isReacted;
      poll.isReacted = !wasReacted;
      poll.likes =
      wasReacted ? (likesBeforeReact > 0 ? likesBeforeReact - 1 : 0) : likesBeforeReact + 1;

      poll.reactPeople = [];
      _reactingPollIds.remove(poll.id);
    });

    pollSyncController.updatePoll(poll);
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = context.themeData.scaffoldBackgroundColor;

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Padding(
                      padding: EdgeInsets.only(right: 12.w),
                      child: Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 20.r,
                        color: context.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Container(
                      height: 44.h,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24.r),
                        border: Border.all(
                          color: context.colorScheme.outline.withOpacity(0.20),
                        ),
                        color: context.colorScheme.surface,
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: _onSearchChanged,
                        style: context.bodyMedium,
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Search',
                          hintStyle: context.bodyMedium?.copyWith(
                            color: context.colorScheme.onSurface.withOpacity(0.5),
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color:
                            context.colorScheme.onSurface.withOpacity(0.65),
                            size: 24.r,
                          ),
                          contentPadding: EdgeInsets.symmetric(vertical: 11.h),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 20.h),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.hashtag,
                    style: context.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: appTextBlue,
                      fontSize: 16.sp,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    'People are posting about this hashtag',
                    style: context.bodyMedium?.copyWith(
                      color: context.colorScheme.onSurface.withOpacity(0.58),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: 24.h),
            Expanded(
              child: Builder(
                builder: (context) {
                  if (_isLoading && _filteredPolls.isEmpty) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (_errorMessage != null && _filteredPolls.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 24.w),
                        child: Text(
                          _errorMessage!,
                          textAlign: TextAlign.center,
                          style: context.bodyMedium,
                        ),
                      ),
                    );
                  }

                  if (_filteredPolls.isEmpty) {
                    return Center(
                      child: Text(
                        'No polls found.',
                        style: context.bodyMedium,
                      ),
                    );
                  }

                  return NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      if (notification.metrics.pixels >=
                          notification.metrics.maxScrollExtent - 200) {
                        _loadMoreIfNeeded();
                      }
                      return false;
                    },
                    child: ListView.separated(
                      padding: EdgeInsets.fromLTRB(20.w, 0, 20.w, 24.h),
                      itemCount: _filteredPolls.length + (_isLoadingMore ? 1 : 0),
                      separatorBuilder: (_, __) => SizedBox(height: 28.h),
                      itemBuilder: (context, index) {
                        if (index >= _filteredPolls.length) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.symmetric(vertical: 8),
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }

                        final item = _filteredPolls[index];

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _HashtagPollHeader(
                              item: item,
                              onAnonymousVoteChanged: (value) {
                                setState(() {
                                  item.voteAnonymously = value;
                                });
                              },
                              onBookmarkTap: () async {
                                final success =
                                await _toggleBookmark(pollId: item.id);

                                if (!mounted) return;

                                if (success) {
                                  setState(() {
                                    item.isBookmarked = !item.isBookmarked;
                                  });

                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        item.isBookmarked
                                            ? 'Bookmark added'
                                            : 'Bookmark removed',
                                      ),
                                    ),
                                  );
                                }
                              },
                              onReportTap: (reason) async {
                                final success = await PollActionsApi.reportPoll(pollId: item.id, reason: reason);

                                if (!mounted) return;

                                if (success) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Poll reported successfully'),
                                    ),
                                  );
                                }
                              },
                              onShareTap: () => _sharePoll(
                                pollId: item.id,
                              ),
                              onEditPollTap: () => _openEditPoll(item),
                              onDeletePollTap: () => _deletePollAndUpdate(item: item),
                              currentUserId: 0,
                            ),
                            SizedBox(height: 14.h),
                            Text(
                              item.question,
                              style: context.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w400,
                                height: 1.45,
                                fontSize: 15.sp,
                              ),
                            ),
                            if (item.hashtag.trim().isNotEmpty) ...[
                              SizedBox(height: 8.h),
                              Text(
                                item.hashtag,
                                style: context.bodyLarge?.copyWith(
                                  color: appTextBlue,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                            SizedBox(height: 12.h),
                            _HashtagPollBody(
                              item: item,
                              onVote: (optionIndex) => _vote(
                                pollIndex: index,
                                optionIndex: optionIndex,
                              ),
                              onOptionTap: (optionIndex) {
                                if (optionIndex < 0 || optionIndex >= item.options.length) {
                                  return;
                                }

                                if (!item.isVoted) {
                                  return;
                                }

                                _openOptionVoters(
                                  context: context,
                                  poll: item,
                                  option: item.options[optionIndex],
                                );
                              },
                            ),
                            SizedBox(height: 14.h),
                            _HashtagActionsRow(
                              likes: item.likes,
                              comments: item.comments,
                              isReacted: item.isReacted,
                              onReactTap: () => _toggleReaction(
                                pollIndex: index,
                              ),
                              onReactCountTap: () => _openReactorsBottomSheet(
                                context: context,
                                poll: item,
                              ),
                              onCommentTap: () => showCommentsBottomSheet(
                                context,
                                pollId: item.id,
                                allowComment: item.allowComment,
                                profileImageUrl: profileController.fullImageUrl,
                                liveCommentStream: _commentRefreshController.stream,
                                onCommentCountChanged: (count) {
                                  if (!mounted) return;

                                  setState(() {
                                    item.comments = count;
                                  });

                                  pollSyncController.updatePoll(item);
                                },
                              ),
                              onPollTap: () {
                                showPollDemographicsBottomSheet(
                                  context,
                                  pollId: item.id,
                                );
                              },
                              onShareTap: () => _sharePoll(
                                pollId: item.id,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HashtagPollHeader extends StatelessWidget {
  final PollFeedItem item;
  final ValueChanged<bool> onAnonymousVoteChanged;
  final VoidCallback onBookmarkTap;
  final ValueChanged<String> onReportTap;
  final VoidCallback onShareTap;
  final VoidCallback onEditPollTap;
  final VoidCallback onDeletePollTap;
  final int currentUserId;

  const _HashtagPollHeader({
    required this.item,
    required this.onAnonymousVoteChanged,
    required this.onBookmarkTap,
    required this.onReportTap,
    required this.onShareTap,
    required this.onEditPollTap,
    required this.onDeletePollTap,
    required this.currentUserId,
  });

  String _displayName(TaggedPersonItem person) {
    return person.name.trim().isNotEmpty
        ? person.name.trim()
        : person.username.replaceAll('@', '').trim();
  }

  String _displayUsername(TaggedPersonItem person) {
    final username = person.username.trim();
    if (username.isEmpty) return '';
    return username.startsWith('@') ? username : '@$username';
  }

  ImageProvider _taggedPersonAvatar(TaggedPersonItem person) {
    final raw = person.profileImageUrl.trim();

    if (raw.isEmpty || raw == 'null') {
      return AssetImage(Assets.images.dummyProfileImageLogo);
    }

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return NetworkImage(raw);
    }

    if (raw.startsWith('/')) {
      return NetworkImage('${ApiConstants.baseUrl}$raw');
    }

    return NetworkImage(raw);
  }

  void _goToOtherProfile(BuildContext context) {
    if (item.isAnonymous) return;
    print(currentUserId);

    if (item.isMyPoll) {
      Get.find<BottomNavController>().changeIndex(4);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) {
          OtherProfileBinding().dependencies();
          return OtherProfileView(
            userId: item.userId,
            userName: item.userName,
            userHandle: item.userHandle,
            profileImageUrl: item.profileImageUrl ?? "",
          );
        },
      ),
    );
  }

  void _goToTaggedProfile(BuildContext context, TaggedPersonItem person) {
    if (person.id == 0) return;

    final displayName = _displayName(person);
    final displayUsername = _displayUsername(person);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) {
          OtherProfileBinding().dependencies();
          return OtherProfileView(
            userId: person.id,
            userName: displayName,
            userHandle: displayUsername,
            profileImageUrl: person.profileImageUrl,
          );
        },
      ),
    );
  }

  void _showOtherTaggedPeoplePopup(
      BuildContext context,
      List<TaggedPersonItem> people,
      ) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        insetPadding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 24.h),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.r),
        ),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 12.h),
          constraints: BoxConstraints(
            maxHeight: 420.h,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 6.h),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Tagged People',
                        style: context.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Icon(
                        Icons.close,
                        size: 20.r,
                        color: context.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 6.h),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: people.length,
                  separatorBuilder: (_, __) => Divider(
                    height: 1,
                    color: appDarkBorder.withOpacity(0.3),
                  ),
                  itemBuilder: (context, index) {
                    final person = people[index];

                    final displayName = _displayName(person);
                    final displayUsername = _displayUsername(person);

                    return ListTile(
                      onTap: () {
                        Navigator.pop(context);

                        openSmartUserProfile(
                          context,
                          userId: person.id,
                          name: _displayName(person),
                          username: _displayUsername(person),
                          imageUrl: person.profileImageUrl,
                        );
                      },
                      leading: CircleAvatar(
                        radius: 22.r,
                        backgroundImage: _taggedPersonAvatar(person),
                      ),
                      title: VerifiedNameRow(
                        name: _displayName(person),
                        isPremium: person.isPremium,
                        style: context.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: _displayUsername(person).isEmpty
                          ? null
                          : Text(
                        _displayUsername(person),
                        style: context.bodySmall,
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FollowIconButton(
                            userId: person.id,
                            initialFollowing: person.isFollowing,
                          ),
                          SizedBox(width: 8.w),
                          UserActionMoreButton(
                            userId: person.id,
                            name: _displayName(person),
                            username: _displayUsername(person),
                            imageUrl: person.profileImageUrl,
                            initialFollowing: person.isFollowing,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InlineSpan _buildTaggedTitle(BuildContext context) {
    final nameStyle = context.labelLarge?.copyWith(
      fontWeight: FontWeight.w700,
    );

    final normalStyle = context.labelMedium?.copyWith(
      fontWeight: FontWeight.w400,
    );

    final taggedPeople = item.taggedPeople;

    TextSpan creatorNameSpan() {
      return TextSpan(
        text: item.userName,
        style: nameStyle,
        recognizer: TapGestureRecognizer()
          ..onTap = item.isAnonymous ? null : () => _goToOtherProfile(context),
      );
    }

    if (taggedPeople.isEmpty) {
      return creatorNameSpan();
    }

    if (taggedPeople.length == 1) {
      final person1 = taggedPeople[0];

      return TextSpan(
        children: [
          creatorNameSpan(),
          TextSpan(
            text: ' with ',
            style: normalStyle,
          ),
          TextSpan(
            text: person1.name,
            style: nameStyle,
            recognizer: TapGestureRecognizer()
              ..onTap = () => _goToTaggedProfile(context, person1),
          ),
        ],
      );
    }

    if (taggedPeople.length == 2) {
      final person1 = taggedPeople[0];
      final person2 = taggedPeople[1];

      return TextSpan(
        children: [
          creatorNameSpan(),
          TextSpan(
            text: ' with ',
            style: normalStyle,
          ),
          TextSpan(
            text: person1.name,
            style: nameStyle,
            recognizer: TapGestureRecognizer()
              ..onTap = () => _goToTaggedProfile(context, person1),
          ),
          TextSpan(
            text: ' and ',
            style: normalStyle,
          ),
          TextSpan(
            text: person2.name,
            style: nameStyle,
            recognizer: TapGestureRecognizer()
              ..onTap = () => _goToTaggedProfile(context, person2),
          ),
        ],
      );
    }

    final person1 = taggedPeople[0];
    final otherPeople = taggedPeople.sublist(1);
    final otherCount = otherPeople.length;

    return TextSpan(
      children: [
        creatorNameSpan(),
        TextSpan(
          text: ' with ',
          style: normalStyle,
        ),
        TextSpan(
          text: person1.name,
          style: nameStyle,
          recognizer: TapGestureRecognizer()
            ..onTap = () => _goToTaggedProfile(context, person1),
        ),
        TextSpan(
          text: ' and ',
          style: normalStyle,
        ),
        TextSpan(
          text: '$otherCount others',
          style: nameStyle,
          recognizer: TapGestureRecognizer()
            ..onTap = () => _showOtherTaggedPeoplePopup(context, otherPeople),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: item.isAnonymous ? null : () => _goToOtherProfile(context),
          child: CircleAvatar(
            radius: 16.r,
            backgroundImage: buildAnonymousOrNetworkAvatar(
              isAnonymous: item.isAnonymous,
              userId: item.userId,
              fallbackId: item.id,
              imageUrl: item.profileImageUrl,
            ),
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: _buildTaggedTitle(context),
              ),
              if (item.isPollOfDay)
                Row(
                  spacing: 4.w,
                  children: [
                    Icon(
                      Icons.star_purple500_outlined,
                      size: 14.r,
                      color: const Color(0xFFF0B100),
                    ),
                    Text(
                      'Poll of the Day!',
                      style: context.bodySmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    )
                  ],
                ),
              if (!item.isPollOfDay)
                Text(item.timeAgo, style: context.bodySmall),
            ],
          ),
        ),
        if (item.isPollOfDay)
          Container(
            padding: EdgeInsets.all(8.r),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0xFFFAFAFA),
            ),
            child: Icon(
              Icons.star_purple500_outlined,
              size: 31.99.r,
              color: const Color(0xFFF0B100),
            ),
          ),
        if (!item.isPollOfDay)
          GestureDetector(
            onTap: () => showPollOptionsBottomSheet(
              context,
              item: item,
              onAnonymousVoteChanged: onAnonymousVoteChanged,
              onBookmarkTap: onBookmarkTap,
              onReportTap: onReportTap,
              onShareTap: onShareTap,
              onEditPollTap: onEditPollTap,
              onDeletePollTap: onDeletePollTap,
            ),
            child: Icon(
              Icons.more_vert,
              color: context.colorScheme.onSurface.withAlpha(180),
              size: 20.r,
            ),
          ),
      ],
    );
  }
}

class _HashtagPollBody extends StatelessWidget {
  final PollFeedItem item;
  final ValueChanged<int> onVote;
  final ValueChanged<int> onOptionTap;

  const _HashtagPollBody({
    required this.item,
    required this.onVote,
    required this.onOptionTap,
  });

  @override
  Widget build(BuildContext context) {
    switch (item.pollType) {
      case PollType.text:
        return _HashtagTextPoll(
          item: item,
          onVote: onVote,
          onOptionTap: onOptionTap,
        );

      case PollType.image:
        return _HashtagImagePoll(
          item: item,
          onVote: onVote,
          onOptionTap: onOptionTap,
        );

      case PollType.imageText:
        return Column(
          children: [
            _HashtagHeaderImage(url: item.headerImageUrl),
            SizedBox(height: 12.h),
            _HashtagTextPoll(
              item: item,
              onVote: onVote,
              onOptionTap: onOptionTap,
            ),
          ],
        );
    }
  }
}

class _HashtagTextPoll extends StatelessWidget {
  final PollFeedItem item;
  final ValueChanged<int> onVote;
  final ValueChanged<int> onOptionTap;

  const _HashtagTextPoll({
    required this.item,
    required this.onVote,
    required this.onOptionTap,
  });

  @override
  Widget build(BuildContext context) {
    final totalVotes = item.totalVotes;

    if (!item.isVoted) {
      return Column(
        children: List.generate(item.options.length, (i) {
          final opt = item.options[i];
          return Padding(
            padding: EdgeInsets.only(bottom: 10.h),
            child: InkWell(
              borderRadius: BorderRadius.circular(8.r),
              onTap: () => onVote(i),
              child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 14.h),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(
                    color: context.colorScheme.outline.withAlpha(120),
                  ),
                ),
                child: Text(
                  opt.title,
                  style: context.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ),
          );
        }),
      );
    }

    return Column(
      children: List.generate(item.options.length, (i) {
        final opt = item.options[i];
        final percent = totalVotes == 0 ? 0.0 : (opt.votes / totalVotes);
        final percentText = (percent * 100).round();
        final isSelected = opt.isChosen;

        return Padding(
          padding: EdgeInsets.only(bottom: 10.h),
          child: _HashtagResultProgressTile(
            title: opt.title,
            votesText: "${opt.votes} votes",
            percentText: "$percentText%",
            percent: percent,
            isSelected: isSelected,
            onTap: () => onOptionTap(i),
          ),
        );
      }),
    );
  }
}

class _HashtagResultProgressTile extends StatelessWidget {
  final String title;
  final String votesText;
  final String percentText;
  final double percent;
  final bool isSelected;
  final VoidCallback onTap;

  const _HashtagResultProgressTile({
    required this.title,
    required this.votesText,
    required this.percentText,
    required this.percent,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final border = context.colorScheme.outline.withAlpha(110);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8.r),
      child: Container(
        height: 48.h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8.r),
          border: Border.all(color: border),
          color: Colors.white.withOpacity(0.04),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8.r),
          child: Stack(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: percent.clamp(0.0, 1.0),
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: isSelected
                          ? const LinearGradient(
                        colors: [Color(0xFFBE9DF6), Color(0xFFA5C7F1)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      )
                          : null,
                      color: isSelected ? null : Colors.white.withOpacity(0.10),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 14.w),
                child: Center(
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: context.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(votesText, style: context.bodySmall),
                      SizedBox(width: 10.w),
                      Text(
                        percentText,
                        style: context.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HashtagImagePoll extends StatelessWidget {
  final PollFeedItem item;
  final ValueChanged<int> onVote;
  final ValueChanged<int> onOptionTap;

  const _HashtagImagePoll({
    required this.item,
    required this.onVote,
    required this.onOptionTap,
  });

  @override
  Widget build(BuildContext context) {
    if (!item.isVoted) {
      return GridView.builder(
        padding: EdgeInsets.zero,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 4.w,
          mainAxisSpacing: 4.h,
          childAspectRatio: 0.98,
        ),
        itemCount: item.options.length,
        itemBuilder: (context, index) {
          return _HashtagImageOptionCard(
            option: item.options[index],
            onTap: () => onVote(index),
          );
        },
      );
    }

    final total = item.totalVotes;

    if (item.options.isEmpty) {
      return const SizedBox.shrink();
    }

    final data = item.options.map((opt) {
      final p = total == 0 ? 0.0 : (opt.votes / total);
      return _HashtagRankedOption(option: opt, percent: p);
    }).toList();

    final leftTop = data[0];
    final rightTop = data.length > 1 ? data[1] : data[0];
    final leftBottom = data.length > 2 ? data[2] : data[0];
    final rightBottom = data.length > 3 ? data[3] : data[0];

    int flexFromPercent(double p) => (p * 100).round().clamp(1, 100) + 10;

    final leftMax =
    [leftTop.percent, leftBottom.percent].reduce((a, b) => a > b ? a : b);
    final rightMax =
    [rightTop.percent, rightBottom.percent].reduce((a, b) => a > b ? a : b);

    final leftColFlex = flexFromPercent(leftMax);
    final rightColFlex = flexFromPercent(rightMax);

    return SizedBox(
      height: 320.h,
      child: Row(
        children: [
          Expanded(
            flex: leftColFlex,
            child: Column(
              children: [
                Expanded(
                  flex: flexFromPercent(leftTop.percent),
                  child: _HashtagVotedImageTile(
                    data: leftTop,
                    isSelected: leftTop.option.isChosen,
                    onTap: () => onOptionTap(0),
                  ),
                ),
                SizedBox(height: 4.h),
                Expanded(
                  flex: flexFromPercent(leftBottom.percent),
                  child: _HashtagVotedImageTile(
                    data: leftBottom,
                    isSelected: leftBottom.option.isChosen,
                    onTap: () => onOptionTap(
                      data.length > 2 ? 2 : 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 4.w),
          Expanded(
            flex: rightColFlex,
            child: Column(
              children: [
                Expanded(
                  flex: flexFromPercent(rightTop.percent),
                  child: _HashtagVotedImageTile(
                    data: rightTop,
                    isSelected: rightTop.option.isChosen,
                    onTap: () => onOptionTap(
                      data.length > 1 ? 1 : 0,
                    ),
                  ),
                ),
                SizedBox(height: 4.h),
                Expanded(
                  flex: flexFromPercent(rightBottom.percent),
                  child: _HashtagVotedImageTile(
                    data: rightBottom,
                    isSelected: rightBottom.option.isChosen,
                    onTap: () => onOptionTap(
                      data.length > 3 ? 3 : 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HashtagImageOptionCard extends StatelessWidget {
  final PollOption option;
  final VoidCallback onTap;

  const _HashtagImageOptionCard({
    required this.option,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final img = option.imageUrl ?? "";

    return ClipRRect(
      borderRadius: BorderRadius.circular(6.r),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            img,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: context.colorScheme.surfaceContainerHighest,
              child: const Icon(Icons.broken_image_outlined),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0),
                  Colors.black.withOpacity(0.75),
                ],
              ),
            ),
          ),
          Positioned(
            left: 12.w,
            right: 12.w,
            bottom: 12.h,
            child: Text(
              option.title,
              style: context.bodyMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w400,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(onTap: onTap),
          ),
        ],
      ),
    );
  }
}

class _HashtagRankedOption {
  final PollOption option;
  final double percent;

  _HashtagRankedOption({
    required this.option,
    required this.percent,
  });
}

class _HashtagVotedImageTile extends StatelessWidget {
  final _HashtagRankedOption data;
  final bool isSelected;
  final VoidCallback onTap;

  const _HashtagVotedImageTile({
    required this.data,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final img = data.option.imageUrl ?? "";
    final percentText = "${(data.percent * 100).round()}%";
    final votesText = "(${data.option.votes} Votes)";

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6.r),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              img,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: context.colorScheme.surfaceContainerHighest,
                child: const Icon(Icons.broken_image_outlined),
              ),
            ),
            Container(color: Colors.black.withOpacity(0.22)),
            if (isSelected)
              Container(
                color: gradientPurple.withOpacity(0.28),
              ),
            Center(
              child: Container(
                width: 90.r,
                height: 90.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withOpacity(0.35),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      percentText,
                      style: context.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      votesText,
                      style: context.bodySmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 12.w,
              right: 12.w,
              bottom: 10.h,
              child: Text(
                data.option.title,
                style: context.bodySmall?.copyWith(
                  color: Colors.white.withOpacity(0.95),
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HashtagHeaderImage extends StatelessWidget {
  final String? url;

  const _HashtagHeaderImage({required this.url});

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10.r),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Image.network(
          url!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            color: context.colorScheme.surfaceContainerHighest,
            child: const Icon(Icons.broken_image_outlined),
          ),
        ),
      ),
    );
  }
}

class _HashtagActionsRow extends StatelessWidget {
  final int likes;
  final int comments;
  final bool isReacted;
  final VoidCallback onReactTap;
  final VoidCallback onReactCountTap;
  final VoidCallback onPollTap;
  final VoidCallback onCommentTap;
  final VoidCallback onShareTap;

  const _HashtagActionsRow({
    required this.likes,
    required this.comments,
    required this.isReacted,
    required this.onReactTap,
    required this.onReactCountTap,
    required this.onPollTap,
    required this.onCommentTap,
    required this.onShareTap,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = context.colorScheme.onSurface.withAlpha(180);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: onReactTap,
              child: Icon(
                isReacted ? Icons.favorite : Icons.favorite_border,
                size: 22.r,
                color: isReacted ? Colors.red : iconColor,
              ),
            ),
            SizedBox(width: 8.w),
            GestureDetector(
              onTap: onReactCountTap,
              child: Text(
                "$likes",
                style: context.bodyMedium,
              ),
            ),
          ],
        ),
        Row(
          children: [
            GestureDetector(
              onTap: onCommentTap,
              child: SvgPicture.asset(
                'images/ic_comment.svg',
                width: 22.r,
                height: 22.r,
                colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
              ),
            ),
            SizedBox(width: 8.w),
            Text(
              "$comments",
              style: context.bodyMedium,
            ),
          ],
        ),
        GestureDetector(
          onTap: onPollTap,
          child: SvgPicture.asset(
            'images/ic_poll.svg',
            width: 22.r,
            height: 22.r,
            colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
          ),
        ),
        GestureDetector(
          onTap: onShareTap,
          child: SvgPicture.asset(
            'images/ic_share.svg',
            width: 22.r,
            height: 22.r,
            colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
          ),
        ),
      ],
    );
  }
}