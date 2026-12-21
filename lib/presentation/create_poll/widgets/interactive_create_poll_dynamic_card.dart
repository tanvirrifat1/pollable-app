import 'package:davebarzz/services/http_json_body.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:davebarzz/config/api_constants.dart';
import 'package:davebarzz/presentation/create_poll/binding/create_poll_binding.dart';
import 'package:davebarzz/presentation/create_poll/create_image_per_option_poll_screen.dart';
import 'package:davebarzz/presentation/create_poll/create_single_image_poll_screen.dart';
import 'package:davebarzz/presentation/create_poll/create_text_only_poll_screen.dart';
import 'package:davebarzz/presentation/create_poll/widgets/create_poll_dynamic_card.dart';
import 'package:davebarzz/presentation/home/comments_bottom_sheet.dart';
import 'package:davebarzz/presentation/home/home.dart';
import 'package:davebarzz/presentation/home/poll_demographics_ui.dart';
import 'package:davebarzz/presentation/home/poll_options_bottom_sheet.dart';
import 'package:davebarzz/presentation/home/reactors_bottom_sheet.dart';
import 'package:davebarzz/presentation/home/vote_option_voters_view.dart';
import 'package:davebarzz/services/secure_storage_service.dart';
import 'package:davebarzz/presentation/common_widgets/poll_sync_controller.dart';
import 'package:davebarzz/presentation/create_poll/controller/create_poll_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import '../../../services/poll_actions_api.dart';
import 'package:davebarzz/services/poll_share_tracker.dart';

class InteractiveCreatePollDynamicCard extends StatefulWidget {
  final PollFeedItem item;
  final bool showInsightAndBoostRow;
  final bool showActions;
  final VoidCallback? onPollChanged;
  final VoidCallback? onPollDeleted;

  const InteractiveCreatePollDynamicCard({
    super.key,
    required this.item,
    required this.showInsightAndBoostRow,
    required this.showActions,
    this.onPollChanged,
    this.onPollDeleted,
  });

  @override
  State<InteractiveCreatePollDynamicCard> createState() =>
      _InteractiveCreatePollDynamicCardState();
}

class _InteractiveCreatePollDynamicCardState
    extends State<InteractiveCreatePollDynamicCard> {
  final SecureStorageService _secureStorageService = SecureStorageService();
  final StreamController<int> _commentRefreshController =
  StreamController<int>.broadcast();
  final StreamController<int> _voteRefreshController =
  StreamController<int>.broadcast();

  final Set<int> _votingPollIds = <int>{};
  final Set<int> _reactingPollIds = <int>{};
  final Set<int> _openingVoterListOptionIds = <int>{};

  late PollFeedItem _item;

  WebSocket? _socket;
  StreamSubscription? _socketSubscription;

  PollSyncController? get _pollSyncController {
    if (Get.isRegistered<PollSyncController>()) {
      return Get.find<PollSyncController>();
    }

    return null;
  }

  @override
  void initState() {
    super.initState();
    _item = widget.item;
    _connectWebSocket();
  }

  @override
  void didUpdateWidget(covariant InteractiveCreatePollDynamicCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.item.id != widget.item.id) {
      _item = widget.item;
      _socketSubscription?.cancel();
      _socket?.close();
      _connectWebSocket();
      return;
    }

    final synced = _pollSyncController?.getUpdatedPoll(widget.item.id);
    if (synced is PollFeedItem) {
      _item = synced;
    }
  }

  @override
  void dispose() {
    _socketSubscription?.cancel();
    _socket?.close();
    _commentRefreshController.close();
    _voteRefreshController.close();
    super.dispose();
  }

  Future<String?> _getToken() async {
    try {
      final dynamic token = await _secureStorageService.getAccessToken();
      if (token is String && token.trim().isNotEmpty) {
        return token;
      }

      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _connectWebSocket() async {
    try {
      final token = await _getToken();

      final uri = Uri.parse(
        token != null && token.trim().isNotEmpty
            ? '${ApiConstants.baseWsUrl}/ws/polls/?token=$token'
            : '${ApiConstants.baseWsUrl}/ws/polls/',
      );

      _socket = await WebSocket.connect(uri.toString());

      _socketSubscription = _socket!.listen(
        _handleSocketMessage,
        onError: (_) {},
        onDone: () {},
        cancelOnError: true,
      );
    } catch (_) {}
  }

  void _handleSocketMessage(dynamic event) {
    try {
      final Map<String, dynamic> jsonData = jsonDecode(event as String);
      final String type = jsonData['type']?.toString() ?? '';

      if (type != 'poll_interaction' && type != 'poll_updated') return;

      final int pollId = _toInt(jsonData['poll_id']);

      Map<String, dynamic>? pollJson;

      if (type == 'poll_interaction') {
        final data = jsonData['data'] as Map<String, dynamic>? ?? {};
        pollJson = data['poll'] as Map<String, dynamic>?;
      } else {
        pollJson = jsonData['data']?['poll'] as Map<String, dynamic>?;
      }

      if (pollJson == null) return;

      final updatedPoll = _mapPollToFeedItem(pollJson);

      if (updatedPoll.id != _item.id && pollId != _item.id) return;
      if (!mounted) return;

      setState(() {
        final oldPoll = _item;

        updatedPoll.isReacted = oldPoll.isReacted;
        updatedPoll.isVoted = oldPoll.isVoted;
        updatedPoll.isBookmarked = oldPoll.isBookmarked;
        updatedPoll.voteAnonymously = oldPoll.voteAnonymously;

        if (type == 'poll_interaction') {
          oldPoll.likes = updatedPoll.likes;
          oldPoll.comments = updatedPoll.comments;
          oldPoll.reactPeople = [];

          for (final newOption in updatedPoll.options) {
            final oldIndex =
            oldPoll.options.indexWhere((e) => e.id == newOption.id);

            if (oldIndex != -1) {
              oldPoll.options[oldIndex].votes = newOption.votes;
            }
          }

          _item = oldPoll;
        } else {
          _item = updatedPoll;
        }
      });

      _pollSyncController?.updatePoll(_item);
      widget.onPollChanged?.call();

      final interactionType = (jsonData['interaction_type'] ?? '').toString();

      if (interactionType == 'comment') {
        _commentRefreshController.add(_item.id);
      }

      if (interactionType == 'vote') {
        _voteRefreshController.add(_item.id);
      }
    } catch (_) {}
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
          'option_id': optionId,
          'is_anonymous': isAnonymous,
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

  Future<void> _vote({
    required int optionIndex,
  }) async {
    if (_item.isVoted) return;
    if (_votingPollIds.contains(_item.id)) return;
    if (optionIndex < 0 || optionIndex >= _item.options.length) return;

    final selectedOption = _item.options[optionIndex];

    setState(() {
      _votingPollIds.add(_item.id);
    });

    final success = await _submitVote(
      pollId: _item.id,
      optionId: selectedOption.id,
      isAnonymous: _item.voteAnonymously,
    );

    if (!mounted) return;

    if (!success) {
      setState(() {
        _votingPollIds.remove(_item.id);
      });
      return;
    }

    setState(() {
      _item.isVoted = true;

      for (final opt in _item.options) {
        opt.isChosen = opt.id == selectedOption.id;
      }

      selectedOption.votes += 1;
      _votingPollIds.remove(_item.id);
    });

    final voters = await _getVotePeople(pollId: _item.id);

    if (!mounted) return;

    setState(() {
      _item.votePeople = voters;

      final Map<int, int> countMap = <int, int>{};

      for (final voter in voters) {
        countMap[voter.optionId] = (countMap[voter.optionId] ?? 0) + 1;
      }

      for (final opt in _item.options) {
        opt.votes = countMap[opt.id] ?? opt.votes;
      }
    });

    _pollSyncController?.updatePoll(_item);
    widget.onPollChanged?.call();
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

  Future<void> _toggleReaction() async {
    if (_reactingPollIds.contains(_item.id)) return;

    setState(() {
      _reactingPollIds.add(_item.id);
    });

    // Count before the request: the polls WebSocket can push the new
    // server count while the request is in flight, so don't add on top of it.
    final likesBeforeReact = _item.likes;
    final success = await _submitReaction(pollId: _item.id);

    if (!mounted) return;

    if (!success) {
      setState(() {
        _reactingPollIds.remove(_item.id);
      });
      return;
    }

    setState(() {
      final wasReacted = _item.isReacted;

      _item.isReacted = !wasReacted;
      _item.likes = wasReacted ? (likesBeforeReact > 0 ? likesBeforeReact - 1 : 0) : likesBeforeReact + 1;
      _item.reactPeople = [];

      _reactingPollIds.remove(_item.id);
    });

    _pollSyncController?.updatePoll(_item);
    widget.onPollChanged?.call();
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


  Future<bool> _deletePoll({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return false;

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/');
      final client = HttpClient();

      try {
        final request = await client.deleteUrl(uri);
        request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        writeJsonBody(request, jsonEncode({
          'poll_id': pollId,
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

  Future<void> _deletePollAndUpdate() async {
    final success = await _deletePoll(pollId: _item.id);

    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to delete poll'),
        ),
      );
      return;
    }

    _pollSyncController?.removePoll(_item.id);
    widget.onPollDeleted?.call();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Poll deleted successfully'),
      ),
    );

    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    }
  }

  Future<List<VoterItem>> _getVotePeople({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return [];

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/$pollId/vote-people/?page_size=1000');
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
            .map(
              (person) => VoterItem(
            userId: _toInt(person['user_id']),
            optionId: _toInt(person['option_id']),
            optionTitle: (person['option_title'] ?? '').toString(),
            name: (person['name'] ?? '').toString(),
            username: '@${(person['username'] ?? '').toString()}',
            imageUrl: (person['image'] ?? '').toString(),
            isFollowing: person['is_following'] == true,
            isPremium: person['is_premium'] == true,
            votedAt: (person['voted_at'] ?? '').toString(),
          ),
        )
            .toList();
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return [];
    }
  }

  Future<void> _openOptionVoters({
    required PollOption option,
  }) async {
    final lockKey = option.id;

    if (_openingVoterListOptionIds.contains(lockKey)) return;
    _openingVoterListOptionIds.add(lockKey);

    try {
      List<VoterItem> voters = _item.votePeople;

      if (voters.isEmpty) {
        voters = await _getVotePeople(pollId: _item.id);

        if (!mounted) return;

        setState(() {
          _item.votePeople = voters;
        });
      }

      final optionVoters =
      voters.where((voter) => voter.optionId == option.id).toList();

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VoteOptionVotersView(
            optionTitle: option.title,
            pollId: _item.id,
            optionId: option.id,
            voters: optionVoters,
            liveVoteStream: _voteRefreshController.stream,
            fetchVoters: _getVotePeople,
          ),
        ),
      );
    } finally {
      _openingVoterListOptionIds.remove(lockKey);
    }
  }

  Future<List<ReactorItem>> _getReactPeople({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return [];

      final uri =
      Uri.parse('${ApiConstants.baseUrl}/polls/$pollId/react-people/');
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
            .map(
              (person) => ReactorItem(
            userId: _toInt(person['user_id']),
            username: '@${(person['username'] ?? '').toString()}',
            name: (person['name'] ?? '').toString(),
            imageUrl: (person['image'] ?? '').toString(),
            isFollowing: person['is_following'] == true,
            isPremium: person['is_premium'] == true,
            reaction: (person['reaction'] ?? '').toString(),
            createdAt: (person['created_at'] ?? '').toString(),
          ),
        )
            .toList();
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return [];
    }
  }

  Future<void> _openReactorsBottomSheet() async {
    final reactors = await _getReactPeople(pollId: _item.id);

    if (!mounted) return;

    setState(() {
      _item.reactPeople = reactors;
      _item.likes = reactors.length;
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

  Future<void> _sharePoll() async {
    PollShareTracker.record(_item.id);
    final link = 'https://pollableapp.com/poll/${_item.id}';

    await Share.share(
      link,
      subject: 'Check out this poll',
    );
  }

  void _openEditPoll() {
    CreatePollBinding().dependencies();

    final controller = Get.find<CreatePollController>();
    controller.resetForm();
    controller.startEditPoll(item: _item);

    Widget screen;

    switch (_item.pollType) {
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

  void _openComments() {
    showCommentsBottomSheet(
      context,
      pollId: _item.id,
      allowComment: _item.allowComment,
      profileImageUrl: null,
      liveCommentStream: _commentRefreshController.stream,
      onCommentCountChanged: (count) {
        if (!mounted) return;

        setState(() {
          _item.comments = count;
        });

        _pollSyncController?.updatePoll(_item);
        widget.onPollChanged?.call();
      },
    );
  }

  void _openOptions() {
    showPollOptionsBottomSheet(
      context,
      item: _item,
      onAnonymousVoteChanged: (value) {
        setState(() {
          _item.voteAnonymously = value;
        });

        _pollSyncController?.updatePoll(_item);
      },
      onBookmarkTap: () async {
        final success = await _toggleBookmark(pollId: _item.id);

        if (!mounted) return;

        if (success) {
          setState(() {
            _item.isBookmarked = !_item.isBookmarked;
          });

          _pollSyncController?.updatePoll(_item);
          widget.onPollChanged?.call();
        }
      },
      onReportTap: (reason) async {
        final success = await PollActionsApi.reportPoll(pollId: _item.id, reason: reason);

        if (!mounted) return;

        if (success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Poll reported successfully'),
            ),
          );
        }
      },
      onShareTap: _sharePoll,
      onEditPollTap: _openEditPoll,
      onDeletePollTap: _deletePollAndUpdate,
    );
  }

  PollFeedItem _mapPollToFeedItem(Map<String, dynamic> json) {
    final String rawTitle = (json['title'] ?? '').toString().trim();
    final List<dynamic> tagsJson = (json['tags'] as List?) ?? [];
    final List<dynamic> optionsJson = (json['options'] as List?) ?? [];
    final Map<String, dynamic> myReaction =
        (json['my_reaction'] as Map<String, dynamic>?) ?? {};

    final String pollTypeRaw = (json['poll_type'] ?? '').toString();
    final String? imageFullUrl = json['image_full_url']?.toString();

    return PollFeedItem(
      id: _toInt(json['id']),
      pollType: _mapPollType(
        pollTypeRaw: pollTypeRaw,
        imageFullUrl: imageFullUrl,
        optionsJson: optionsJson,
      ),
      isPollOfDay: _item.isPollOfDay,
      userName: (json['user_info']?['name'] ??
          json['user_info']?['username'] ??
          _item.userName)
          .toString(),
      timeAgo: _item.timeAgo,
      question: _cleanQuestion(rawTitle),
      hashtag: _extractHashtag(rawTitle, tagsJson),
      profileImageUrl: (json['user_info']?['full_image'] ??
          json['user_info']?['profile_image'] ??
          json['user_info']?['image'] ??
          _item.profileImageUrl ??
          '')
          .toString(),
      headerImageUrl: imageFullUrl ?? _item.headerImageUrl,
      options: optionsJson
          .whereType<Map<String, dynamic>>()
          .map(
            (option) => PollOption(
          id: _toInt(option['id']),
          title: (option['title'] ?? '').toString(),
          imageUrl: option['image']?.toString(),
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
      isBookmarked: json['is_bookmarked'] == true,
      voteAnonymously: _item.voteAnonymously,
      votePeople: _item.votePeople,
      reactPeople: _item.reactPeople,
      taggedPeople: _item.taggedPeople,
      userId: _toInt(json['user_info']?['id'] ?? json['user']),
      userHandle: '@${(json['user_info']?['username'] ?? '').toString()}',
      isAnonymous: json['is_anonymous'] == true,
      isMyPoll: json['is_my_poll'] == true,
      privacy: (json['privacy'] ?? _item.privacy).toString(),
      allowComment: json['allow_comment'] == true,
      topics: _item.topics,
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

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final synced = _pollSyncController?.getUpdatedPoll(_item.id);

    if (synced is PollFeedItem) {
      _item = synced;
    }

    return CreatePollDynamicCard(
      item: _item,
      showInsightAndBoostRow: widget.showInsightAndBoostRow,
      showActions: widget.showActions,
      onVote: (optionIndex) => _vote(optionIndex: optionIndex),
      onOptionTap: (optionIndex) {
        if (optionIndex < 0 || optionIndex >= _item.options.length) return;

        _openOptionVoters(
          option: _item.options[optionIndex],
        );
      },
      onReactTap: _toggleReaction,
      onReactCountTap: _openReactorsBottomSheet,
      onCommentTap: _openComments,
      onDemographyTap: () {
        showPollDemographicsBottomSheet(
          context,
          pollId: _item.id,
        );
      },
      onShareTap: _sharePoll,
      onMoreTap: _openOptions,
    );
  }
}