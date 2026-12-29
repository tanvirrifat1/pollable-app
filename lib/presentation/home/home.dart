import 'package:davebarzz/services/http_json_body.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:davebarzz/presentation/home/poll_demographics_ui.dart';
import 'package:davebarzz/presentation/home/poll_options_bottom_sheet.dart';
import 'package:davebarzz/presentation/home/reactors_bottom_sheet.dart';
import 'package:davebarzz/presentation/home/vote_option_voters_view.dart';
import 'package:davebarzz/presentation/profile_section/profile_screen.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:get/get_navigation/src/root/parse_route.dart';
import 'package:get/get_rx/src/rx_workers/rx_workers.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';
import 'package:get/get_state_manager/src/simple/get_state.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';

import '../../config/api_constants.dart';
import '../../config/colors.dart';
import '../../config/context_extension.dart';
import '../../data/models/ads/ad_model.dart';
import '../../domain/usecases/get_ads_usecase.dart';
import '../../domain/usecases/record_ad_response_usecase.dart';
import '../../gen/assets.gen.dart';
import '../../services/secure_storage_service.dart';
import '../common_widgets/bottom_nav_controller.dart';
import '../common_widgets/poll_sync_controller.dart';
import '../common_widgets/user_social_action_helper.dart';
import '../create_poll/binding/create_poll_binding.dart';
import '../create_poll/boost_poll_screen.dart';
import '../create_poll/controller/create_poll_controller.dart';
import '../create_poll/create_image_per_option_poll_screen.dart';
import '../create_poll/create_single_image_poll_screen.dart';
import '../create_poll/create_text_only_poll_screen.dart';
import '../create_poll/poll_insights_screen.dart';
import '../profile_section/controller/profile_controller.dart';
import '../sign_in/sign_in.dart';
import 'binding/other_profile_binding.dart';
import 'comments_bottom_sheet.dart';
import 'controller/notification_navigation_controller.dart';
import 'controller/notifications_controller.dart';
import 'controller/shared_poll_controller.dart';
import 'hashtag_polls_view.dart';
import 'notifications_view.dart';
import 'other_profile_view.dart';
import '../../services/poll_actions_api.dart';
import 'package:davebarzz/services/poll_share_tracker.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _pageController = PageController();
  // The feed is a normal scrolling list (polls one after another), not one
  // poll per full-screen page.
  final ScrollController _feedScrollController = ScrollController();

  void _handleFeedScroll() {
    if (!_feedScrollController.hasClients) return;
    final position = _feedScrollController.position;
    if (position.pixels >= position.maxScrollExtent - 600) {
      _loadMoreIfNeeded(_items.length - 1);
    }
  }
  final SecureStorageService _secureStorageService = SecureStorageService();
  final PollSyncController pollSyncController = Get.find();

  late final GetAdsUseCase _getAdsUseCase;
  late final RecordAdResponseUseCase _recordAdResponseUseCase;

  WebSocket? _socket;
  StreamSubscription? _socketSubscription;
  final StreamController<int> _commentRefreshController =
  StreamController<int>.broadcast();
  final StreamController<int> _voteRefreshController =
  StreamController<int>.broadcast();

  final Set<int> _openingVoterListOptionIds = <int>{};

  final List<PollFeedItem> _items = [];

  final List<AdModel> _ads = [];

  static const int _adInterval = 10;

  int _currentIndex = 0;
  int _offset = 0;
  final int _limit = 10;

  // double _lastPageValue = 0.0;
  // bool _isTopBarVisible = true;

  bool _isConnecting = false;
  bool _isInitialLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  bool _pollOfDayLoaded = false;
  String? _errorMessage;
  bool _isGuestUser = true;

  final Set<int> _votingPollIds = <int>{};
  final Set<int> _reactingPollIds = <int>{};

  int _currentUserId = 0;

  // Set while a pull-to-refresh waits for the first feed page.
  Completer<void>? _refreshCompleter;

  ProfileController? get profileController {
    if (Get.isRegistered<ProfileController>()) {
      return Get.find<ProfileController>();
    }

    return null;
  }

  @override
  void initState() {
    super.initState();
    _feedScrollController.addListener(_handleFeedScroll);

    _getAdsUseCase = Get.find<GetAdsUseCase>();
    _recordAdResponseUseCase = Get.find<RecordAdResponseUseCase>();

    Future.microtask(() async {
      final token = await _getToken();

      if (!mounted) return;

      setState(() {
        _isGuestUser = token == null || token.trim().isEmpty;
      });

      if (!_isGuestUser) {
        profileController?.fetchProfile();
      }

      _loadAds();
      _connectWebSocket();
    });
  }

  /*void _handlePageScroll() {
    if (!_pageController.hasClients) return;

    final currentPage = _pageController.page ?? 0.0;
    final diff = currentPage - _lastPageValue;

    if (diff.abs() < 0.01) return;

    // Scrolling down: page value increases
    if (diff > 0 && _isTopBarVisible) {
      setState(() {
        _isTopBarVisible = false;
      });
    }

    // Scrolling up: page value decreases
    if (diff < 0 && !_isTopBarVisible) {
      setState(() {
        _isTopBarVisible = true;
      });
    }

    _lastPageValue = currentPage;
  }*/

  @override
  void dispose() {
    // _pageController.removeListener(_handlePageScroll);
    _socketSubscription?.cancel();
    _socket?.close();
    _pageController.dispose();
    _feedScrollController.removeListener(_handleFeedScroll);
    _feedScrollController.dispose();
    _commentRefreshController.close();
    _voteRefreshController.close();
    super.dispose();
  }

  void _syncPollsFromExternal(List<PollFeedItem> updatedPolls) {
    for (final updated in updatedPolls) {
      final index = _items.indexWhere((e) => e.id == updated.id);
      if (index != -1) {
        _items[index] = updated;
      }
    }
  }

  void _applySyncedPolls() {
    _items.removeWhere((item) => pollSyncController.isPollDeleted(item.id));

    for (int i = 0; i < _items.length; i++) {
      final updated = pollSyncController.getUpdatedPoll(_items[i].id);
      if (updated != null) {
        _items[i] = updated;
      }
    }
  }

  /// Pull-to-refresh: fetch the first feed page again (reconnecting the
  /// socket if it dropped) and replace the list with it.
  Future<void> _refreshFeed() {
    final pending = _refreshCompleter;
    if (pending != null) return pending.future;

    final completer = Completer<void>();
    _refreshCompleter = completer;

    if (!_isGuestUser) profileController?.fetchProfile();
    unawaited(_loadAds());

    if (_socket != null && _socket!.readyState == WebSocket.open) {
      _requestFeed(offset: 0);
    } else {
      _socketSubscription?.cancel();
      _socket?.close();
      _socket = null;
      _isConnecting = false;
      unawaited(_connectWebSocket(showLoader: _items.isEmpty));
    }

    // Never leave the spinner running if the server does not answer.
    return completer.future.timeout(
      const Duration(seconds: 15),
      onTimeout: () {
        if (identical(_refreshCompleter, completer)) _refreshCompleter = null;
      },
    );
  }

  /// A centred message that can still be pulled down to refresh.
  Widget _buildPullableMessage(Widget message) {
    final topInset = MediaQuery.of(context).padding.top + _TopBar.fixedHeight;
    return RefreshIndicator(
      onRefresh: _refreshFeed,
      edgeOffset: topInset,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: constraints.maxHeight,
            child: Center(child: message),
          ),
        ),
      ),
    );
  }

  void _finishRefresh() {
    final completer = _refreshCompleter;
    _refreshCompleter = null;
    if (completer != null && !completer.isCompleted) completer.complete();
  }

  Future<void> _connectWebSocket({bool showLoader = true}) async {
    if (_isConnecting) return;

    setState(() {
      _isConnecting = true;
      if (showLoader) _isInitialLoading = true;
      _errorMessage = null;
    });

    try {
      final token = await _getToken();

      /*if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }*/

      final uri = Uri.parse(
        token != null && token.trim().isNotEmpty
            ? '${ApiConstants.baseWsUrl}/ws/polls/?token=$token'
            : '${ApiConstants.baseWsUrl}/ws/polls/',
      );

      _socket = await WebSocket.connect(uri.toString());

      _socketSubscription = _socket!.listen(
        _handleSocketMessage,
        onDone: _handleSocketDone,
        onError: (error) {
          _finishRefresh();
          if (mounted) {
            setState(() {
              _errorMessage = error.toString();
              _isInitialLoading = false;
              _isConnecting = false;
            });
          }
        },
        cancelOnError: true,
      );
    } catch (e) {
      _finishRefresh();
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isInitialLoading = false;
          _isConnecting = false;
        });
      }
    }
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
        _requestFeed(offset: 0);
        return;
      }

      if (type == 'poll_of_the_day') {
        final pollData = jsonData['data']?['poll'];
        if (pollData is Map<String, dynamic>) {
          final pollItem = _mapPollToFeedItem(
            pollData,
            isPollOfDay: true,
          );

          setState(() {
            _pollOfDayLoaded = true;
            _addOrReplacePoll(pollItem, insertAtTop: true);
          });

          unawaited(_loadTaggedPeopleForPoll(pollItem));
        }
        return;
      }

      if (type == 'feed') {
        final data = jsonData['data'] as Map<String, dynamic>? ?? {};
        final polls = (data['polls'] as List?) ?? [];

        final newItems = polls
            .whereType<Map<String, dynamic>>()
            .map((poll) => _mapPollToFeedItem(poll))
            .toList();

        final isRefresh = _refreshCompleter != null;

        setState(() {
          if (isRefresh) {
            // Start over from the first page; poll of the day stays on top.
            _items.removeWhere((e) => !e.isPollOfDay);
            _offset = 0;
            _errorMessage = null;
          }

          final countBefore = _items.length;
          for (final item in newItems) {
            _addOrReplacePoll(item);
          }

          // The backend feed is circular (offset wraps around), so once a page
          // brings no new polls we have shown everything: stop loading more.
          final addedNew = _items.length > countBefore;
          _hasMore = newItems.length == _limit && addedNew;
          _offset += _limit;

          _isInitialLoading = false;
          _isLoadingMore = false;
          _isConnecting = false;
        });

        if (isRefresh) _finishRefresh();

        for (final item in newItems) {
          unawaited(_loadTaggedPeopleForPoll(item));
        }

        return;
      }

      if (type == 'poll_updated') {
        final pollData = jsonData['data']?['poll'];

        if (pollData is Map<String, dynamic>) {
          final updatedPoll = _mapPollToFeedItem(pollData);

          if (!mounted) return;

          setState(() {
            final existingIndex = _items.indexWhere((e) => e.id == updatedPoll.id);

            if (existingIndex != -1) {
              final oldPoll = _items[existingIndex];

              updatedPoll.isReacted = oldPoll.isReacted;
              updatedPoll.isVoted = oldPoll.isVoted;
              updatedPoll.isBookmarked = oldPoll.isBookmarked;
              updatedPoll.voteAnonymously = oldPoll.voteAnonymously;

              _items[existingIndex] = updatedPoll;
            } else {
              _addOrReplacePoll(updatedPoll);
            }

            _applySyncedPolls();
          });

          unawaited(_loadTaggedPeopleForPoll(updatedPoll));
        }

        return;
      }

      if (type == 'poll_interaction') {
        final int pollId = _toInt(jsonData['poll_id']);
        final String interactionType =
        (jsonData['interaction_type'] ?? '').toString();

        final Map<String, dynamic> data =
            (jsonData['data'] as Map<String, dynamic>?) ?? {};

        final Map<String, dynamic>? pollJson =
        data['poll'] as Map<String, dynamic>?;

        if (pollJson == null) return;

        final updatedPoll = _mapPollToFeedItem(pollJson);

        if (!mounted) return;

        setState(() {
          final index = _items.indexWhere((e) => e.id == pollId);

          if (index != -1) {
            final oldPoll = _items[index];

            // Common updates
            oldPoll.likes = updatedPoll.likes;
            oldPoll.comments = updatedPoll.comments;

// Do not overwrite current user's heart state from other users' WebSocket events.
            oldPoll.reactPeople = [];

            // ✅ Vote count update only
            for (final newOption in updatedPoll.options) {
              final oldIndex = oldPoll.options.indexWhere((e) => e.id == newOption.id);
              if (oldIndex != -1) {
                oldPoll.options[oldIndex].votes = newOption.votes;

                // ✅ Only accept selected state when this device already voted
                if (oldPoll.isVoted) {
                  oldPoll.options[oldIndex].isChosen =
                      oldPoll.options[oldIndex].isChosen;
                }
              }
            }

            // ✅ Very important:
            // Do NOT update oldPoll.isVoted from WebSocket for other people's interaction.
            // Your own vote is handled inside _vote() after API success.
          }
        });

        // ✅ if comment bottom sheet is open, refresh it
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
        _isInitialLoading = false;
        _isLoadingMore = false;
        _isConnecting = false;
      });
    }
  }

  void _requestFeed({required int offset}) {
    if (_socket == null) return;

    final message = jsonEncode({
      "action": "get_feed",
      "limit": _limit,
      "offset": offset,
    });

    _socket!.add(message);
  }

  Future<void> _loadAds() async {
    try {
      final result = await _getAdsUseCase.call();

      if (!mounted) return;

      setState(() {
        _ads
          ..clear()
          ..addAll(result.where((ad) => ad.isActive));
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _ads.clear();
      });
    }
  }

  List<_HomeFeedItem> get _feedItems {
    final items = <_HomeFeedItem>[];

    if (_items.isEmpty) return items;

    int adSlotIndex = 0;

    for (int i = 0; i < _items.length; i++) {
      items.add(
        _HomeFeedItem.poll(
          poll: _items[i],
          pollIndex: i,
        ),
      );

      /*final shouldInsertAd = (i + 1) % _adInterval == 0;

      if (shouldInsertAd && _ads.isNotEmpty) {
        items.add(
          _HomeFeedItem.ad(
            ad: _ads[adSlotIndex % _ads.length],
          ),
        );

        adSlotIndex++;
      }*/
    }

    return items;
  }

  Future<void> _openAd(AdModel ad) async {
    try {
      await _recordAdResponseUseCase.call(adId: ad.id);
    } catch (_) {}

    final link = ad.linkUrl.trim();

    if (link.isEmpty) return;

    final uri = Uri.tryParse(link);

    if (uri == null) return;

    await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
  }

  void _goToLogin() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const SignIn(),
      ),
    );
  }

  bool _blockGuestInteraction() {
    if (!_isGuestUser) return false;

    _goToLogin();
    return true;
  }

  Future<bool> _submitVote({
    required int pollId,
    required int optionId,
    required bool isAnonymous,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/$pollId/vote/',
      );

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

    final existingIndex = _items.indexWhere((e) => e.id == poll.id);
    if (existingIndex == -1) return;

    setState(() {
      _items[existingIndex].taggedPeople = taggedPeople;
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
    final lockKey = option.id;

    if (_openingVoterListOptionIds.contains(lockKey)) return;
    _openingVoterListOptionIds.add(lockKey);

    try {
      List<VoterItem> voters = poll.votePeople;

      if (voters.isEmpty) {
        voters = await _getVotePeople(pollId: poll.id);

        if (!mounted) return;

        setState(() {
          poll.votePeople = voters;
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
            pollId: poll.id,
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

  Future<bool> _submitReaction({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/$pollId/react/',
      );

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

  void _loadMoreIfNeeded(int index) {
    if (!_hasMore || _isLoadingMore || _socket == null) return;
    if (_items.isEmpty) return;

    final triggerIndex = _items.length - 2;
    if (index < triggerIndex) return;

    setState(() {
      _isLoadingMore = true;
    });

    _requestFeed(offset: _offset);
  }

  void _addOrReplacePoll(
      PollFeedItem item, {
        bool insertAtTop = false,
      }) {
    final existingIndex = _items.indexWhere((e) => e.id == item.id);

    if (existingIndex != -1) {
      _items[existingIndex] = item;
      return;
    }

    if (insertAtTop) {
      _items.insert(0, item);
    } else {
      _items.add(item);
    }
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

  PollFeedItem _mapPollToFeedItem(
      Map<String, dynamic> json, {
        bool isPollOfDay = false,
      }) {
    final String rawTitle = (json['title'] ?? '').toString().trim();
    final List<dynamic> tagsJson = (json['tags'] as List?) ?? [];
    final List<dynamic> optionsJson = (json['options'] as List?) ?? [];
    final Map<String, dynamic> myReaction =
        (json['my_reaction'] as Map<String, dynamic>?) ?? {};

    final String hashtag = _extractHashtag(rawTitle, tagsJson);
    final String question = _cleanQuestion(rawTitle);
    final String pollTypeRaw = (json['poll_type'] ?? '').toString();
    final String? imageFullUrl = json['image_full_url']?.toString();

    return PollFeedItem(
      id: _toInt(json['id']),
      pollType: _mapPollType(
        pollTypeRaw: pollTypeRaw,
        imageFullUrl: imageFullUrl,
        optionsJson: optionsJson,
      ),
      isPollOfDay: isPollOfDay,
      userName: (json['user_info']?['name'] ??
          json['user_info']?['username'] ??
          'Unknown User')
          .toString(),
      timeAgo: _timeAgo(
        DateTime.tryParse((json['created_at'] ?? '').toString()),
      ),
      question: question,
      hashtag: hashtag,
      profileImageUrl: (json['user_info']?['full_image'] ??
          json['user_info']?['profile_image'] ??
          json['user_info']?['image'] ??
          '')
          .toString(),
      headerImageUrl: imageFullUrl,
      options: optionsJson
          .whereType<Map<String, dynamic>>()
          .map((option) => PollOption(
        id: _toInt(option['id']),
        title: (option['title'] ?? '').toString(),
        imageUrl: option['image']?.toString(),
        votes: _toInt(option['vote_count']),
        isChosen:
        _toInt(myReaction['voted_option_id']) == _toInt(option['id']),
      ))
          .toList(),
      likes: _toInt(json['react_count']),
      comments: _toInt(json['comment_count']),
      isVoted: myReaction['is_voted'] == true,
      isReacted: myReaction['is_reacted'] == true,
      isVoteCountNormalized: true,
      isBookmarked: json['is_bookmarked'] == true,
      voteAnonymously: false,
      votePeople: const [],
      reactPeople: const [],
      taggedPeople: ((json['tagged_people'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map((person) {
        final userInfo = person['user_info'] as Map<String, dynamic>? ?? {};

        return TaggedPersonItem(
          id: _toInt(person['id']),
          name: (userInfo['name'] ?? '').toString(),
          username: (userInfo['username'] ?? person['user_username'] ?? '').toString(),
          phone: '',
          profileImageUrl: _normalizeImageUrl(
            userInfo['full_image'] ??
                userInfo['profile_image'] ??
                userInfo['image'],
          ),
          isFollowing: person['is_following'] == true,
          isPremium: person['is_premium'] == true,
        );
      })
          .toList(),
      userId: _toInt(json['user_info']?['id'] ?? json['user']),
      userHandle: '@${(json['user_info']?['username'] ?? '').toString()}',
      isAnonymous: json['is_anonymous'] == true,
      isMyPoll: json['is_my_poll'] == true,
      privacy: (json['privacy'] ?? 'everyone').toString(),
      allowComment: json['allow_comment'] == true,
      topics: ((json['topics'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(
            (topic) => PollTopicItem(
          id: _toInt(topic['id']),
          title: (topic['title'] ?? '').toString(),
          image: (topic['image'] ?? '').toString(),
        ),
      )
          .toList(),
    );
  }

  Future<List<ReactorItem>> _getReactPeople({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/$pollId/react-people/',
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

  Future<void> _vote({
    required int pollIndex,
    required int optionIndex,
  }) async {
    if (pollIndex < 0 || pollIndex >= _items.length) return;

    final poll = _items[pollIndex];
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

      final Map<int, int> countMap = <int, int>{};

      for (final voter in voters) {
        countMap[voter.optionId] = (countMap[voter.optionId] ?? 0) + 1;
      }

      for (final opt in poll.options) {
        opt.votes = countMap[opt.id] ?? 0;
      }
    });
  }

  Future<bool> _toggleBookmark({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/$pollId/bookmark/',
      );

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

  Future<void> _deletePollAndUpdate({
    required PollFeedItem item,
  }) async {
    final success = await _deletePoll(pollId: item.id);

    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to delete poll'),
        ),
      );
      return;
    }

    setState(() {
      _items.removeWhere((e) => e.id == item.id);

      if (_currentIndex >= _items.length && _items.isNotEmpty) {
        _currentIndex = _items.length - 1;
      } else if (_items.isEmpty) {
        _currentIndex = 0;
      }
    });

    try {
      pollSyncController.removePoll(item.id);
    } catch (_) {}

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Poll deleted successfully'),
      ),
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

  Future<void> _toggleReaction({
    required int pollIndex,
  }) async {
    if (pollIndex < 0 || pollIndex >= _items.length) return;

    final poll = _items[pollIndex];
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
  }

  @override
  Widget build(BuildContext context) {
    final feedItems = _feedItems;

    final currentFeedItem = feedItems.isNotEmpty &&
        _currentIndex >= 0 &&
        _currentIndex < feedItems.length
        ? feedItems[_currentIndex]
        : null;

    final PollFeedItem? currentItem = currentFeedItem?.isPoll == true
        ? currentFeedItem!.poll
        : null;

    return Scaffold(
      body: Stack(
        children: [
          if (_isInitialLoading)
            const Center(
              child: CircularProgressIndicator(),
            )
          else if (_errorMessage != null && _items.isEmpty)
            _buildPullableMessage(
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: context.bodyMedium,
                ),
              ),
            )
          else if (_items.isEmpty)
              _buildPullableMessage(
                Text(
                  'No polls found.',
                  style: context.bodyMedium,
                ),
              )
            else
              GetBuilder<PollSyncController>(
                builder: (_) {
                  _applySyncedPolls();

                  final feedItems = _feedItems;

                  return RefreshIndicator(
                    onRefresh: _refreshFeed,
                    // The top bar floats over the list: show the spinner below it.
                    edgeOffset: MediaQuery.of(context).padding.top +
                        _TopBar.fixedHeight,
                    child: ListView.separated(
                    controller: _feedScrollController,
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(
                      top: MediaQuery.of(context).padding.top +
                          _TopBar.fixedHeight,
                      // Room for the bottom navigation bar and the + button.
                      bottom: 110.h + MediaQuery.of(context).padding.bottom,
                    ),
                    itemCount: feedItems.length + (_hasMore ? 1 : 0),
                    separatorBuilder: (context, index) => Divider(
                      height: 1,
                      thickness: 6.h,
                      color: context.colorScheme.outline.withValues(alpha: 0.25),
                    ),
                    itemBuilder: (context, index) {
                      if (index >= feedItems.length) {
                        // Short feeds never scroll, so ask for more when the
                        // loader row is built.
                        WidgetsBinding.instance.addPostFrameCallback(
                          (_) => _loadMoreIfNeeded(_items.length - 1),
                        );
                        return Padding(
                          padding: EdgeInsets.symmetric(vertical: 24.h),
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }

                      final feedItem = feedItems[index];

                      if (feedItem.isAd) {
                        final ad = feedItem.ad!;

                        return _AdFullScreenPage(
                          ad: ad,
                          pageController: _pageController,
                          pageIndex: index,
                          topBarHeight: _TopBar.fixedHeight,
                          onTap: () => _openAd(ad),
                        );
                      }

                      final item = feedItem.poll!;
                      final realPollIndex = feedItem.pollIndex;

                      return _PollFullScreenPage(
                        item: item,
                        pollIndex: index,
                        pageController: _pageController,
                        topBarHeight: _TopBar.fixedHeight,
                        onVote: (optionIndex) {
                          if (_blockGuestInteraction()) return;

                          _vote(
                            pollIndex: realPollIndex,
                            optionIndex: optionIndex,
                          );
                        },
                        onOptionTap: (optionIndex) {
                          if (_blockGuestInteraction()) return;

                          if (optionIndex < 0 || optionIndex >= item.options.length) {
                            return;
                          }

                          _openOptionVoters(
                            context: context,
                            poll: item,
                            option: item.options[optionIndex],
                          );
                        },
                        onReactTap: () {
                          if (_blockGuestInteraction()) return;

                          _toggleReaction(pollIndex: realPollIndex);
                        },
                        onReactCountTap: () {
                          if (_blockGuestInteraction()) return;

                          _openReactorsBottomSheet(
                            context: context,
                            poll: item,
                          );
                        },
                        onCommentTap: () {
                          if (_blockGuestInteraction()) return;

                          showCommentsBottomSheet(
                            context,
                            pollId: item.id,
                            allowComment: item.allowComment,
                            profileImageUrl: profileController?.fullImageUrl,
                            liveCommentStream: _commentRefreshController.stream,
                            onCommentCountChanged: (count) {
                              if (!mounted) return;
                              setState(() {
                                item.comments = count;
                              });
                            },
                          );
                        },
                        allPolls: _items,
                        onAnonymousVoteChanged: (value) {
                          if (_blockGuestInteraction()) return;

                          setState(() {
                            item.voteAnonymously = value;
                          });
                        },
                        onBookmarkTap: () async {
                          if (_blockGuestInteraction()) return;

                          final success = await _toggleBookmark(pollId: item.id);
                          if (!mounted) return;

                          if (success) {
                            setState(() {
                              item.isBookmarked = !item.isBookmarked;
                            });
                          }

                          pollSyncController.updatePoll(item);
                        },
                        onReportTap: (reason) async {
                          if (_blockGuestInteraction()) return;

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
                        onShareTap: () {
                          if (_blockGuestInteraction()) return;

                          _sharePoll(pollId: item.id);
                        },
                        onEditPollTap: () {
                          if (_blockGuestInteraction()) return;

                          _openEditPoll(item);
                        },
                        onDeletePollTap: () {
                          if (_blockGuestInteraction()) return;

                          _deletePollAndUpdate(item: item);
                        },
                        currentUserId: _currentUserId,
                        isGuestUser: _isGuestUser,
                        onLoginTap: _goToLogin,
                      );
                    },
                  ),
                  );
                },
              ),

          /*AnimatedSlide(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            offset: _isTopBarVisible ? Offset.zero : const Offset(0, -1.2),
            child: Obx(
                  () => _TopBar(
                isPollOfDay: currentItem?.isPollOfDay ?? false,
                profileImageUrl: profileController?.fullImageUrl,
              ),
            ),
          ),*/
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _TopBar(
              isPollOfDay: currentItem?.isPollOfDay ?? false,
              profileImageUrl: _isGuestUser ? null : profileController?.fullImageUrl,
              isGuestUser: _isGuestUser,
              onLoginTap: _goToLogin,
            ),
          ),
        ],
      ),
    );
  }
}

enum _HomeFeedItemType {
  poll,
  ad,
}

class _HomeFeedItem {
  final _HomeFeedItemType type;
  final PollFeedItem? poll;
  final AdModel? ad;
  final int pollIndex;

  const _HomeFeedItem._({
    required this.type,
    this.poll,
    this.ad,
    this.pollIndex = -1,
  });

  factory _HomeFeedItem.poll({
    required PollFeedItem poll,
    required int pollIndex,
  }) {
    return _HomeFeedItem._(
      type: _HomeFeedItemType.poll,
      poll: poll,
      pollIndex: pollIndex,
    );
  }

  factory _HomeFeedItem.ad({
    required AdModel ad,
  }) {
    return _HomeFeedItem._(
      type: _HomeFeedItemType.ad,
      ad: ad,
    );
  }

  bool get isPoll => type == _HomeFeedItemType.poll;

  bool get isAd => type == _HomeFeedItemType.ad;
}

class PollTopicItem {
  final int id;
  final String title;
  final String image;

  PollTopicItem({
    required this.id,
    required this.title,
    required this.image,
  });
}


class _AdFullScreenPage extends StatelessWidget {
  final AdModel ad;
  final PageController pageController;
  final int pageIndex;
  final double topBarHeight;
  final VoidCallback onTap;

  const _AdFullScreenPage({
    required this.ad,
    required this.pageController,
    required this.pageIndex,
    required this.topBarHeight,
    required this.onTap,
  });

  ImageProvider _companyLogoProvider() {
    final logo = ad.companyLogoUrl.trim().isNotEmpty
        ? ad.companyLogoUrl.trim()
        : ad.companyLogo.trim();

    if (logo.isNotEmpty) {
      return NetworkImage(logo);
    }

    return AssetImage(Assets.images.dummyProfileImageLogo);
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = context.themeData.scaffoldBackgroundColor;

    return AnimatedBuilder(
      animation: pageController,
      builder: (context, child) {
        return Container(
          color: bgColor,
          child: Builder(
            builder: (context) {
              // A card in the feed list: as tall as its content.
              return SizedBox(
                width: double.infinity,
                child: Padding(
                  padding: EdgeInsets.only(
                    left: 20.w,
                    right: 20.w,
                    top: 16.h,
                    bottom: 16.h,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _AdHeader(
                        ad: ad,
                        logoProvider: _companyLogoProvider(),
                        onTap: onTap,
                      ),
                      SizedBox(height: 8.h),
                      GestureDetector(
                        onTap: onTap,
                        behavior: HitTestBehavior.opaque,
                        child: Text(
                          ad.title,
                          style: context.bodyMedium?.copyWith(
                            height: 1.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      SizedBox(height: 10.h),
                      SizedBox(
                        height: 220.h,
                        child: GestureDetector(
                          onTap: onTap,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16.r),
                            child: Container(
                              width: double.infinity,
                              color: appDarkBorder.withOpacity(0.12),
                              child: ad.isVideo
                                  ? _AutoPlayAdVideo(url: ad.file)
                                  : _AdBannerImage(url: ad.file),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _AdHeader extends StatelessWidget {
  final AdModel ad;
  final ImageProvider logoProvider;
  final VoidCallback onTap;

  const _AdHeader({
    required this.ad,
    required this.logoProvider,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: onTap,
          child: CircleAvatar(
            radius: 16.r,
            backgroundImage: logoProvider,
          ),
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: GestureDetector(
            onTap: onTap,
            behavior: HitTestBehavior.opaque,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ad.companyName.trim().isNotEmpty
                      ? ad.companyName.trim()
                      : 'Sponsored',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Ads',
                  style: context.bodySmall,
                ),
              ],
            ),
          ),
        ),

        // No 3 dots for ads
      ],
    );
  }
}

class _AdBannerImage extends StatelessWidget {
  final String url;

  const _AdBannerImage({
    required this.url,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = url.trim();

    if (imageUrl.isEmpty) {
      return const Center(
        child: Icon(Icons.image_not_supported_outlined),
      );
    }

    return Image.network(
      imageUrl,
      width: double.infinity,
      height: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) {
        return const Center(
          child: Icon(Icons.broken_image_outlined),
        );
      },
    );
  }
}

class _AutoPlayAdVideo extends StatefulWidget {
  final String url;

  const _AutoPlayAdVideo({
    required this.url,
  });

  @override
  State<_AutoPlayAdVideo> createState() => _AutoPlayAdVideoState();
}

class _AutoPlayAdVideoState extends State<_AutoPlayAdVideo> {
  VideoPlayerController? _controller;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initVideo();
  }

  Future<void> _initVideo() async {
    final videoUrl = widget.url.trim();

    if (videoUrl.isEmpty) {
      setState(() => _hasError = true);
      return;
    }

    final controller = VideoPlayerController.networkUrl(
      Uri.parse(videoUrl),
    );

    try {
      await controller.initialize();
      await controller.setLooping(true);
      await controller.setVolume(0);
      await controller.play();

      if (!mounted) return;

      setState(() {
        _controller = controller;
      });
    } catch (_) {
      await controller.dispose();

      if (!mounted) return;

      setState(() {
        _hasError = true;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    if (_hasError) {
      return const Center(
        child: Icon(Icons.videocam_off_outlined),
      );
    }

    if (controller == null || !controller.value.isInitialized) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    return FittedBox(
      fit: BoxFit.cover,
      child: SizedBox(
        width: controller.value.size.width,
        height: controller.value.size.height,
        child: VideoPlayer(controller),
      ),
    );
  }
}


class _PollFullScreenPage extends StatelessWidget {
  final PollFeedItem item;
  final int pollIndex;
  final PageController pageController;
  final double topBarHeight;
  // final String? profileImageUrl;
  final ValueChanged<int> onVote;
  final VoidCallback onReactTap;
  final List<PollFeedItem> allPolls;
  final ValueChanged<int> onOptionTap;
  final VoidCallback onReactCountTap;
  final VoidCallback onCommentTap;
  final ValueChanged<bool> onAnonymousVoteChanged;
  final VoidCallback onBookmarkTap;
  final ValueChanged<String> onReportTap;
  final VoidCallback onShareTap;
  final VoidCallback onEditPollTap;
  final VoidCallback onDeletePollTap;
  final int currentUserId;
  final bool isGuestUser;
  final VoidCallback onLoginTap;

  const _PollFullScreenPage({
    required this.item,
    required this.pollIndex,
    required this.pageController,
    required this.topBarHeight,
    // this.profileImageUrl,
    required this.onVote,
    required this.onReactTap,
    required this.allPolls,
    required this.onOptionTap,
    required this.onReactCountTap,
    required this.onCommentTap,
    required this.onAnonymousVoteChanged,
    required this.onBookmarkTap,
    required this.onReportTap,
    required this.onShareTap,
    required this.onEditPollTap,
    required this.onDeletePollTap,
    required this.currentUserId,
    required this.isGuestUser,
    required this.onLoginTap,
  });

  List<String> _splitHashtags(String hashtagText) {
    return hashtagText
        .split(RegExp(r'\s+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty && e.startsWith('#'))
        .toList();
  }

  String _normalizeHashtagQuery(String hashtag) {
    return hashtag
        .replaceAll('#', '')
        .replaceAll('_', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = context.themeData.scaffoldBackgroundColor;

    return AnimatedBuilder(
      animation: pageController,
      builder: (context, child) {
        final currentPage = pageController.hasClients
            ? (pageController.page ?? pageController.initialPage.toDouble())
            : pollIndex.toDouble();

        final distance = (currentPage - pollIndex).abs().clamp(0.0, 1.0);
        final gradientOpacity = item.isPollOfDay ? (1.0 - distance) : 0.0;

        return Container(
          color: bgColor,
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: Opacity(
                    opacity: gradientOpacity,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            const Color(0xFF4A90E2).withOpacity(0.2),
                            const Color(0xFF7D3AED).withOpacity(0.2),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              /*SafeArea(
                child: SizedBox(
                  height: _TopBar.fixedHeight,
                  child: _TopBar(
                    isPollOfDay: item.isPollOfDay,
                    profileImageUrl: profileImageUrl,
                  ),
                ),
              ),*/

              Builder(
                builder: (context) {
                  // A card in the feed list: as tall as its content.
                  return SizedBox(
                    width: double.infinity,
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: 20.w,
                        right: 20.w,
                        top: 16.h,
                        bottom: 4.h,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _PollHeader(
                            item: item,
                            onAnonymousVoteChanged: onAnonymousVoteChanged,
                            onBookmarkTap: onBookmarkTap,
                            onReportTap: onReportTap,
                            onShareTap: onShareTap,
                            onEditPollTap: onEditPollTap,
                            onDeletePollTap: onDeletePollTap,
                            currentUserId: currentUserId,
                            isGuestUser: isGuestUser,
                            onLoginTap: onLoginTap,
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            item.question,
                            style: context.bodyMedium?.copyWith(
                              height: 1.5,
                            ),
                          ),
                          if (item.hashtag.trim().isNotEmpty) ...[
                            SizedBox(height: 6.h),
                            Wrap(
                              spacing: 6.w,
                              runSpacing: 4.h,
                              children: _splitHashtags(item.hashtag).map((tag) {
                                return GestureDetector(
                                  onTap: () {
                                    if (isGuestUser) {
                                      onLoginTap();
                                      return;
                                    }

                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => HashtagPollsView(
                                          hashtag: tag,
                                          allPolls: allPolls,
                                          initialQuery: _normalizeHashtagQuery(tag),
                                        ),
                                      ),
                                    );
                                  },
                                  child: Text(
                                    tag,
                                    style: context.bodyMedium.copyWith(
                                      color: appTextBlue,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                          SizedBox(height: 10.h),
                          _PollBody(
                            item: item,
                            onVote: onVote,
                            onOptionTap: onOptionTap,
                            fitContent: true,
                          ),
                          SizedBox(height: 12.h),
                          if (item.isMyPoll) ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                GestureDetector(
                                  onTap: () {
                                    context.screenPush(PollInsightsScreen(item: item));
                                  },
                                  child: Text(
                                    'See insights',
                                    style: TextStyle(
                                      fontSize: 16.sp,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFF4F7BFF),
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    context.screenPush(BoostPollScreen(item: item));
                                  },
                                  child: Container(
                                    height: 44.h,
                                    alignment: Alignment.center,
                                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [gradientBlue, gradientPurple],
                                      ),
                                      borderRadius: BorderRadius.circular(8.r),
                                    ),
                                    child: Text(
                                      'Boost Poll',
                                      style: TextStyle(
                                        fontSize: 16.sp,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: 15.h),
                          ],
                          _ActionsRow(
                            likes: item.likes,
                            comments: item.comments,
                            isReacted: item.isReacted,
                            onReactTap: onReactTap,
                            onReactCountTap: onReactCountTap,
                            onCommentTap: onCommentTap,
                            onPollTap: () {
                              if (isGuestUser) {
                                onLoginTap();
                                return;
                              }

                              showPollDemographicsBottomSheet(
                                context,
                                pollId: item.id,
                              );
                            },
                            onShareTap: onShareTap,
                          ),
                          SizedBox(height: 8.h),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PollBody extends StatelessWidget {
  final PollFeedItem item;
  final ValueChanged<int> onVote;
  final ValueChanged<int> onOptionTap;

  /// When true the body is laid out for a scrolling list: it gets a height
  /// that matches its content instead of filling the available space.
  final bool fitContent;

  const _PollBody({
    required this.item,
    required this.onVote,
    required this.onOptionTap,
    this.fitContent = false,
  });

  // Text options are sized between 44.h and 72.h by _TextPoll; 52.h with an
  // 8.h gap matches its compact look.
  double _textOptionsHeight() {
    final count = item.options.length;
    if (count == 0) return 0;
    final gap = count >= 6 ? 6.h : 8.h;
    return count * 52.h + (count - 1) * gap;
  }

  // Mirrors _ImagePoll's 2-column grid (spacing 4, aspect ratio 0.9).
  double _imageOptionsHeight(BuildContext context) {
    final count = item.options.length;
    if (count == 0) return 0;
    final width = MediaQuery.of(context).size.width - 40.w;
    final tileHeight = ((width - 4.w) / 2) / 0.9;
    final rows = (count / 2).ceil();
    return rows * tileHeight + (rows - 1) * 4.h;
  }

  Widget _buildFitContent(BuildContext context) {
    final textPoll = _TextPoll(
      item: item,
      onVote: onVote,
      onOptionTap: onOptionTap,
      pollOfTheDay: item.isPollOfDay,
    );

    switch (item.pollType) {
      case PollType.text:
        final height = _textOptionsHeight();
        if (height == 0) return const SizedBox.shrink();
        return SizedBox(height: height, child: textPoll);

      case PollType.image:
        final height = _imageOptionsHeight(context);
        if (height == 0) return const SizedBox.shrink();
        return SizedBox(
          height: height,
          child: _ImagePoll(
            item: item,
            onVote: onVote,
            onOptionTap: onOptionTap,
          ),
        );

      case PollType.imageText:
        final optionsHeight = _textOptionsHeight();
        final hasImage = (item.headerImageUrl ?? '').trim().isNotEmpty;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasImage)
              SizedBox(
                height: 200.h,
                width: double.infinity,
                child: _HeaderImage(url: item.headerImageUrl),
              ),
            if (hasImage && optionsHeight > 0) SizedBox(height: 10.h),
            if (optionsHeight > 0)
              SizedBox(height: optionsHeight, child: textPoll),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (fitContent) return _buildFitContent(context);

    switch (item.pollType) {
      case PollType.text:
        return SizedBox.expand(
          child: _TextPoll(
            item: item,
            onVote: onVote,
            onOptionTap: onOptionTap,
            pollOfTheDay: item.isPollOfDay,
          ),
        );

      case PollType.image:
        return SizedBox.expand(
          child: _ImagePoll(
            item: item,
            onVote: onVote,
            onOptionTap: onOptionTap,
          ),
        );

      case PollType.imageText:
        return LayoutBuilder(
          builder: (context, constraints) {
            final totalHeight = constraints.maxHeight;
            final imageHeight = totalHeight <= 260.h ? totalHeight * 0.38 : 170.h;

            return Column(
              children: [
                SizedBox(
                  height: imageHeight.clamp(90.h, 170.h),
                  width: double.infinity,
                  child: _HeaderImage(url: item.headerImageUrl),
                ),
                SizedBox(height: 10.h),
                Expanded(
                  child: _TextPoll(
                    item: item,
                    onVote: onVote,
                    onOptionTap: onOptionTap,
                    pollOfTheDay: item.isPollOfDay,
                  ),
                ),
              ],
            );
          },
        );
    }
  }
}

class _TopBar extends StatefulWidget {
  static double get fixedHeight => 58.h;

  final bool isPollOfDay;
  final String? profileImageUrl;
  final bool isGuestUser;
  final VoidCallback onLoginTap;

  const _TopBar({
    required this.isPollOfDay,
    required this.profileImageUrl,
    required this.isGuestUser,
    required this.onLoginTap,
  });

  @override
  State<_TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<_TopBar> {
  bool _isOpeningNotifications = false;

  Future<void> _openNotifications(BuildContext context) async {
    if (_isOpeningNotifications) return;

    if (widget.isGuestUser) {
      widget.onLoginTap();
      return;
    }

    if (!Get.isRegistered<NotificationsController>()) {
      widget.onLoginTap();
      return;
    }

    _isOpeningNotifications = true;

    try {
      final notificationsController = Get.find<NotificationsController>();

      if (!context.mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const NotificationsView(),
        ),
      );

      unawaited(notificationsController.fetchUnreadCount());
      unawaited(notificationsController.fetchLatestNotifications());
    } finally {
      Future.delayed(const Duration(milliseconds: 400), () {
        _isOpeningNotifications = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = context.themeData.scaffoldBackgroundColor;
    final topInset = MediaQuery.of(context).padding.top;

    return Container(
      height: topInset + _TopBar.fixedHeight,
      decoration: BoxDecoration(
        color: widget.isPollOfDay ? null : bgColor,
        gradient: widget.isPollOfDay
            ? const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFBE9DF6),
            Color(0xFFA5C7F1),
          ],
        )
            : null,
      ),
      child: Padding(
        padding: EdgeInsets.only(top: topInset),
        child: SizedBox(
          height: _TopBar.fixedHeight,
          child: Column(
            children: [
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20.w),
                  child: Row(
                    children: [
                      if (widget.isGuestUser)
                        SizedBox(width: 40.r)
                      else
                        GestureDetector(
                          onTap: () {
                            if (Get.isRegistered<BottomNavController>()) {
                              Get.find<BottomNavController>().changeIndex(4);
                            }
                          },
                          child: CircleAvatar(
                            radius: 20.r,
                            backgroundImage: widget.profileImageUrl != null &&
                                widget.profileImageUrl!.trim().isNotEmpty
                                ? NetworkImage(widget.profileImageUrl!.trim())
                                : AssetImage(Assets.images.dummyProfileImageLogo),
                          ),
                        ),
                      const Spacer(),
                      Image.asset(Assets.images.logo.path, height: 40.h),
                      const Spacer(),
                      if (widget.isGuestUser || !Get.isRegistered<NotificationsController>())
                        GestureDetector(
                          onTap: widget.onLoginTap,
                          child: Container(
                            height: 34.h,
                            padding: EdgeInsets.symmetric(horizontal: 14.w),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [gradientBlue, gradientPurple],
                              ),
                              borderRadius: BorderRadius.circular(20.r),
                            ),
                            child: Text(
                              'Login',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 13.sp,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        )
                      else
                        Obx(() {
                          final notificationsController = Get.find<NotificationsController>();

                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => _openNotifications(context),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Icon(
                                  Icons.notifications_none_rounded,
                                  color: context.colorScheme.onSurface,
                                  size: 24.r,
                                ),
                                if (notificationsController.unreadCount.value > 0)
                                  Positioned(
                                    right: -5.w,
                                    top: -5.h,
                                    child: Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: 5.w,
                                        vertical: 2.h,
                                      ),
                                      constraints: BoxConstraints(
                                        minWidth: 18.w,
                                        minHeight: 18.h,
                                      ),
                                      decoration: const BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                      ),
                                      alignment: Alignment.center,
                                      child: Text(
                                        notificationsController.unreadCount.value > 99
                                            ? '99+'
                                            : notificationsController.unreadCount.value.toString(),
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10.sp,
                                          fontWeight: FontWeight.w700,
                                          height: 1,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
              Divider(
                color: appDarkBorder.withOpacity(0.5),
                height: 0.5.h,
              ),
            ],
          ),
        ),
      ),
    );
  }
}



const List<String> _anonymousAvatarAssets = [
  // 'images/anonymous/anonymous_boys (1).jpg',
  // 'images/anonymous/anonymous_boys (5).jpg',
  // 'images/anonymous/anonymous_boys (7).jpg',
  // 'images/anonymous/anonymous_girl (1).jpg',
  // 'images/anonymous/anonymous_girl (2).jpg',
  // 'images/anonymous/anonymous_girl (3).jpg',
  // 'images/anonymous/anonymous_girl (4).jpg',
  // 'images/anonymous/anonymous_girl (5).jpg',
  // 'images/anonymous/anonymous_girl (6).jpg',
  // 'images/anonymous/anonymous_girl (7).jpg',
  // 'images/anonymous/anonymous_girl (8).jpg',
  // 'images/anonymous/anonymous_girl (9).jpg',
  // 'images/anonymous/anonymous_girl (10).jpg',
  'images/profile_img.png',
];

String _getAnonymousAvatarAsset({
  required int userId,
  required int pollId,
}) {
  final int seed = userId > 0 ? userId : pollId;
  final int index = seed.abs() % _anonymousAvatarAssets.length;
  return _anonymousAvatarAssets[index];
}

ImageProvider _buildPollCreatorAvatar(PollFeedItem item) {
  if (item.isAnonymous) {
    return AssetImage(
      _getAnonymousAvatarAsset(
        userId: item.userId,
        pollId: item.id,
      ),
    );
  }

  final String profileImageUrl = item.profileImageUrl?.trim() ?? '';

  if (profileImageUrl.isNotEmpty) {
    return NetworkImage(profileImageUrl);
  }

  return AssetImage(Assets.images.dummyProfileImageLogo);
}



class _PollHeader extends StatelessWidget {
  final PollFeedItem item;
  final ValueChanged<bool> onAnonymousVoteChanged;
  final VoidCallback onBookmarkTap;
  final ValueChanged<String> onReportTap;
  final VoidCallback onShareTap;
  final VoidCallback onEditPollTap;
  final VoidCallback onDeletePollTap;
  final int currentUserId;
  final bool isGuestUser;
  final VoidCallback onLoginTap;

  const _PollHeader({
    required this.item,
    required this.onAnonymousVoteChanged,
    required this.onBookmarkTap,
    required this.onReportTap,
    required this.onShareTap,
    required this.onEditPollTap,
    required this.onDeletePollTap,
    required this.currentUserId,
    required this.isGuestUser,
    required this.onLoginTap,
  });

  void _goToOtherProfile(BuildContext context) {
    if (isGuestUser) {
      onLoginTap();
      return;
    }

    if (item.isAnonymous) return;
    print(currentUserId);

    if (item.isMyPoll) {
      if (Get.isRegistered<BottomNavController>()) {
        Get.find<BottomNavController>().changeIndex(4);
      }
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

  ImageProvider _taggedPersonAvatar(String imageUrl) {
    final raw = imageUrl.trim();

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

  void _goToTaggedProfile(BuildContext context, TaggedPersonItem person) {
    if (isGuestUser) {
      onLoginTap();
      return;
    }

    if (person.id == 0) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) {
          OtherProfileBinding().dependencies();
          return OtherProfileView(
            userId: person.id,
            userName: person.name,
            userHandle: '@${person.username}',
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

                    return ListTile(
                      onTap: () {
                        Navigator.pop(context);

                        if (isGuestUser) {
                          onLoginTap();
                          return;
                        }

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
                        backgroundImage: _taggedPersonAvatar(person.profileImageUrl),
                      ),
                      title: VerifiedNameRow(
                        name: _displayName(person),
                        isPremium: person.isPremium,
                        style: context.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        '@${person.username}',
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: item.isAnonymous ? null : () => _goToOtherProfile(context),
          child: CircleAvatar(
            radius: 16.r,
            backgroundImage: _buildPollCreatorAvatar(item),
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
            onTap: () {
              if (isGuestUser) {
                onLoginTap();
                return;
              }

              showPollOptionsBottomSheet(
                context,
                item: item,
                onAnonymousVoteChanged: onAnonymousVoteChanged,
                onBookmarkTap: onBookmarkTap,
                onReportTap: onReportTap,
                onShareTap: onShareTap,
                onEditPollTap: onEditPollTap,
                onDeletePollTap: onDeletePollTap,
              );
            },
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

class _TextPoll extends StatefulWidget {
  final PollFeedItem item;
  final ValueChanged<int> onVote;
  final bool pollOfTheDay;
  final ValueChanged<int> onOptionTap;

  const _TextPoll({
    required this.item,
    required this.onVote,
    required this.onOptionTap,
    required this.pollOfTheDay,
  });

  @override
  State<_TextPoll> createState() => _TextPollState();
}

class _TextPollState extends State<_TextPoll> {
  bool voteDone = false;

  double _safeOptionHeight({
    required double maxHeight,
    required int optionCount,
    required double gap,
  }) {
    if (optionCount <= 0) return 52.h;

    final totalGap = (optionCount - 1) * gap;
    final availableHeight = maxHeight - totalGap;

    if (availableHeight <= 0) return 44.h;

    final calculatedHeight = availableHeight / optionCount;

    if (calculatedHeight < 44.h) return 44.h;
    if (calculatedHeight > 72.h) return 72.h;

    return calculatedHeight;
  }

  Widget _buildScrollableOptions({
    required BuildContext context,
    required bool voted,
    required int totalVotes,
  }) {
    final optionCount = widget.item.options.length;
    final gap = optionCount >= 6 ? 6.h : 8.h;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        children: List.generate(optionCount, (i) {
          final opt = widget.item.options[i];
          final percent = totalVotes == 0
              ? 0.0
              : (opt.votes / totalVotes).clamp(0.0, 1.0);

          return Padding(
            padding: EdgeInsets.only(
              bottom: i == optionCount - 1 ? 0 : gap,
            ),
            child: SizedBox(
              height: 52.h,
              child: voted
                  ? _ResultProgressTile(
                title: opt.title,
                votesText: opt.votes.toString(),
                percentText: '${(percent * 100).toStringAsFixed(0)}%',
                percent: percent,
                isSelected: opt.isChosen,
                isVoted: voted,
                voteDone: voteDone,
                onTap: () => widget.onOptionTap(i),
              )
                  : InkWell(
                borderRadius: BorderRadius.circular(8.r),
                onTap: () {
                  setState(() {
                    voteDone = true;
                  });
                  widget.onVote(i);
                },
                child: Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(horizontal: 14.w),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(
                      color: widget.pollOfTheDay
                          ? context.colorScheme.onSurface.withOpacity(0.2)
                          : context.colorScheme.outline,
                      width: 1,
                    ),
                    color: Colors.transparent,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      opt.title,
                      style: context.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w400,
                        height: 1.1,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalVotes = widget.item.totalVotes;
    final isVoted = widget.item.isVoted;

    return LayoutBuilder(
      builder: (context, constraints) {
        final optionCount = widget.item.options.length;

        if (optionCount == 0) {
          return const SizedBox.shrink();
        }

        final maxHeight = constraints.maxHeight;

        if (maxHeight <= 80.h) {
          return _buildScrollableOptions(
            context: context,
            voted: isVoted,
            totalVotes: totalVotes,
          );
        }

        final gap = optionCount >= 6 ? 6.h : 8.h;
        final optionHeight = _safeOptionHeight(
          maxHeight: maxHeight,
          optionCount: optionCount,
          gap: gap,
        );

        final needsScroll =
            (optionHeight * optionCount) + ((optionCount - 1) * gap) > maxHeight;

        final content = Column(
          children: List.generate(optionCount, (i) {
            final opt = widget.item.options[i];
            final percent = totalVotes == 0
                ? 0.0
                : (opt.votes / totalVotes).clamp(0.0, 1.0);

            return Padding(
              padding: EdgeInsets.only(
                bottom: i == optionCount - 1 ? 0 : gap,
              ),
              child: SizedBox(
                height: optionHeight,
                child: isVoted
                    ? _ResultProgressTile(
                  title: opt.title,
                  votesText: opt.votes.toString(),
                  percentText:
                  '${(percent * 100).toStringAsFixed(0)}%',
                  percent: percent,
                  isSelected: opt.isChosen,
                  isVoted: isVoted,
                  voteDone: voteDone,
                  onTap: () => widget.onOptionTap(i),
                )
                    : InkWell(
                  borderRadius: BorderRadius.circular(8.r),
                  onTap: () {
                    setState(() {
                      voteDone = true;
                    });
                    widget.onVote(i);
                  },
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(horizontal: 14.w),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(
                        color: widget.pollOfTheDay
                            ? context.colorScheme.onSurface.withOpacity(0.2)
                            : context.colorScheme.outline,
                        width: 1,
                      ),
                      color: Colors.transparent,
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        opt.title,
                        style: context.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w400,
                          height: 1.1,
                          fontSize: optionHeight < 46.h ? 13.sp : null,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
        );

        if (needsScroll) {
          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: content,
          );
        }

        return content;
      },
    );
  }
}

class _VotedTextOption extends StatelessWidget {
  final String title;
  final int voteCount;
  final double percent;
  final bool isSelected;
  final VoidCallback onTap;

  const _VotedTextOption({
    required this.title,
    required this.voteCount,
    required this.percent,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final safePercent = percent.clamp(0.0, 1.0);

    return InkWell(
      borderRadius: BorderRadius.circular(8.r),
      onTap: onTap,
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8.r),
              border: Border.all(
                color: isSelected
                    ? const Color(0xFF6D5DF6)
                    : context.colorScheme.outline,
                width: 1,
              ),
            ),
          ),
          FractionallySizedBox(
            widthFactor: safePercent,
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF6D5DF6).withOpacity(0.16),
                borderRadius: BorderRadius.circular(8.r),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.bodyMedium?.copyWith(
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                SizedBox(width: 8.w),
                Text(
                  voteCount.toString(),
                  style: context.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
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

class _ResultProgressTile extends StatefulWidget {
  final String title;
  final String votesText;
  final String percentText;
  final double percent;
  final bool isSelected;
  final bool isVoted;
  final bool voteDone;
  final VoidCallback onTap;

  const _ResultProgressTile({
    required this.title,
    required this.votesText,
    required this.percentText,
    required this.percent,
    required this.isSelected,
    required this.isVoted,
    required this.voteDone,
    required this.onTap,
  });

  @override
  State<_ResultProgressTile> createState() => _ResultProgressTileState();
}

class _ResultProgressTileState extends State<_ResultProgressTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 900),
      vsync: this,
    );

    _animation =
        Tween<double>(begin: 0.0, end: widget.percent).animate(_controller);
    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant _ResultProgressTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.percent != widget.percent) {
      _animation =
          Tween<double>(begin: 0.0, end: widget.percent).animate(_controller);
      _controller
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final border = context.colorScheme.outline;

    return InkWell(
      borderRadius: BorderRadius.circular(8.r),
      onTap: widget.onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8.r),
            border: Border.all(color: border),
            /*color: widget.isSelected
                ? gradientPurple.withOpacity(0.3)
                : Colors.white.withOpacity(0.04),*/
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8.r),
            child: Stack(
              children: [
                widget.isVoted && !widget.voteDone
                    ? Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: widget.percent.clamp(0.0, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: widget.isSelected
                            ? const LinearGradient(
                          colors: [Color(0xFFBE9DF6), Color(0xFFA5C7F1)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        )
                            : null,
                        color: widget.isSelected
                            ? null
                            : context.colorScheme.secondaryContainer,
                      ),
                    ),
                  ),
                )
                    : Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (ctx, child) {
                      return FractionallySizedBox(
                        widthFactor: _animation.value.clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: widget.isSelected
                                ? const LinearGradient(
                              colors: [Color(0xFFBE9DF6), Color(0xFFA5C7F1)],
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                            )
                                : null,
                            color: widget.isSelected
                                ? null
                                : context.colorScheme.secondaryContainer,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14.w),
                  child: Center(
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.title,
                            style: context.bodyMedium?.copyWith(
                              // color: widget.isSelected ? Colors.white : null,
                              fontWeight: FontWeight.w500,
                              fontSize: 13.sp,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          widget.votesText,
                          style: context.bodySmall?.copyWith(),
                        ),
                        SizedBox(width: 10.w),
                        Text(
                          widget.percentText,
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
      ),
    );
  }
}

class _ImagePoll extends StatefulWidget {
  final PollFeedItem item;
  final ValueChanged<int> onVote;
  final ValueChanged<int> onOptionTap;

  const _ImagePoll({
    required this.item,
    required this.onVote,
    required this.onOptionTap,
  });

  @override
  State<_ImagePoll> createState() => _ImagePollState();
}

class _ImagePollState extends State<_ImagePoll> {
  bool voteDone = false;

  int flexFromPercent(double p) => (p * 100).round().clamp(1, 100) + 10;

  @override
  Widget build(BuildContext context) {
    if (!widget.item.isVoted) {
      return SizedBox.expand(
        child: GridView.builder(
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 4.w,
            mainAxisSpacing: 4.h,
            childAspectRatio: 0.9,
          ),
          itemCount: widget.item.options.length,
          itemBuilder: (context, index) {
            return _ImageOptionCard(
              option: widget.item.options[index],
              onTap: () {
                widget.onVote(index);
                setState(() {
                  voteDone = true;
                });
              },
            );
          },
        ),
      );
    }

    final total = widget.item.totalVotes;

    final data = widget.item.options.map((opt) {
      final p = total == 0 ? 0.0 : (opt.votes / total);
      return _RankedOption(option: opt, percent: p);
    }).toList();

    if (data.isEmpty) {
      return const SizedBox.shrink();
    }

    if (data.length == 1) {
      return SizedBox.expand(
        child: _VotedImageTile(
          data: data[0],
          isSelected: data[0].option.isChosen,
          revealProgress: 1,
          onTap: () => widget.onOptionTap(
            widget.item.options.indexWhere((e) => e.id == data[0].option.id),
          ),
        ),
      );
    }

    if (data.length == 2) {
      return SizedBox.expand(
        child: Row(
          children: [
            Expanded(
              child: _VotedImageTile(
                data: data[0],
                isSelected: data[0].option.isChosen,
                revealProgress: 1,
                onTap: () => widget.onOptionTap(
                  widget.item.options.indexWhere((e) => e.id == data[0].option.id),
                ),
              ),
            ),
            SizedBox(width: 4.w),
            Expanded(
              child: _VotedImageTile(
                data: data[1],
                isSelected: data[1].option.isChosen,
                revealProgress: 1,
                onTap: () => widget.onOptionTap(
                  widget.item.options.indexWhere((e) => e.id == data[1].option.id),
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (data.length == 3) {
      final topLeft = data[0];
      final topRight = data[1];
      final bottom = data[2];

      final topLeftFlex = flexFromPercent(topLeft.percent).toDouble();
      final topRightFlex = flexFromPercent(topRight.percent).toDouble();

      final topLeftRatio = topLeftFlex / (topLeftFlex + topRightFlex);

      return SizedBox.expand(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final totalWidth = constraints.maxWidth;
            final totalHeight = constraints.maxHeight;
            final gap = 4.w;

            return TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 450),
              curve: Curves.easeInOut,
              tween: Tween<double>(
                begin: voteDone ? 0.0 : 1.0,
                end: 1.0,
              ),
              builder: (context, t, child) {
                final animatedTopLeftRatio = lerpDouble(0.5, topLeftRatio, t)!;

                final usableWidth = totalWidth - gap;
                final topLeftWidth = usableWidth * animatedTopLeftRatio;
                final topRightWidth = usableWidth - topLeftWidth;

                final usableHeight = totalHeight - 4.h;
                final topHeight = usableHeight * 0.58;
                final bottomHeight = usableHeight - topHeight;

                return Column(
                  children: [
                    SizedBox(
                      height: topHeight,
                      child: Row(
                        children: [
                          SizedBox(
                            width: topLeftWidth,
                            child: _VotedImageTile(
                              data: topLeft,
                              isSelected: topLeft.option.isChosen,
                              revealProgress: t,
                              onTap: () => widget.onOptionTap(
                                widget.item.options
                                    .indexWhere((e) => e.id == topLeft.option.id),
                              ),
                            ),
                          ),
                          SizedBox(width: gap),
                          SizedBox(
                            width: topRightWidth,
                            child: _VotedImageTile(
                              data: topRight,
                              isSelected: topRight.option.isChosen,
                              revealProgress: t,
                              onTap: () => widget.onOptionTap(
                                widget.item.options
                                    .indexWhere((e) => e.id == topRight.option.id),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 4.h),
                    SizedBox(
                      height: bottomHeight,
                      width: double.infinity,
                      child: _VotedImageTile(
                        data: bottom,
                        isSelected: bottom.option.isChosen,
                        revealProgress: t,
                        onTap: () => widget.onOptionTap(
                          widget.item.options
                              .indexWhere((e) => e.id == bottom.option.id),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      );
    }

    final leftTop = data[0];
    final rightTop = data[1];
    final leftBottom = data[2];
    final rightBottom = data[3];

    final leftMax =
    [leftTop.percent, leftBottom.percent].reduce((a, b) => a > b ? a : b);
    final rightMax =
    [rightTop.percent, rightBottom.percent].reduce((a, b) => a > b ? a : b);

    final leftColFlex = flexFromPercent(leftMax).toDouble();
    final rightColFlex = flexFromPercent(rightMax).toDouble();

    final leftTopFlex = flexFromPercent(leftTop.percent).toDouble();
    final leftBottomFlex = flexFromPercent(leftBottom.percent).toDouble();
    final rightTopFlex = flexFromPercent(rightTop.percent).toDouble();
    final rightBottomFlex = flexFromPercent(rightBottom.percent).toDouble();

    return SizedBox.expand(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final totalWidth = constraints.maxWidth;
          final totalHeight = constraints.maxHeight;
          final gap = 4.w;

          return TweenAnimationBuilder<double>(
            duration: const Duration(milliseconds: 450),
            curve: Curves.easeInOut,
            tween: Tween<double>(
              begin: voteDone ? 0.0 : 1.0,
              end: 1.0,
            ),
            builder: (context, t, child) {
              final leftWidthRatioStart = 0.5;
              final leftWidthRatioEnd =
                  leftColFlex / (leftColFlex + rightColFlex);
              final leftWidthRatio =
              lerpDouble(leftWidthRatioStart, leftWidthRatioEnd, t)!;
              final rightWidthRatio = 1 - leftWidthRatio;

              final usableWidth = totalWidth - gap;
              final leftWidth = usableWidth * leftWidthRatio;
              final rightWidth = usableWidth * rightWidthRatio;

              final leftTopRatioStart = 0.5;
              final leftTopRatioEnd =
                  leftTopFlex / (leftTopFlex + leftBottomFlex);
              final leftTopRatio =
              lerpDouble(leftTopRatioStart, leftTopRatioEnd, t)!;

              final rightTopRatioStart = 0.5;
              final rightTopRatioEnd =
                  rightTopFlex / (rightTopFlex + rightBottomFlex);
              final rightTopRatio =
              lerpDouble(rightTopRatioStart, rightTopRatioEnd, t)!;

              final usableHeight = totalHeight - 4.h;
              final leftTopHeight = usableHeight * leftTopRatio;
              final leftBottomHeight = usableHeight - leftTopHeight;

              final rightTopHeight = usableHeight * rightTopRatio;
              final rightBottomHeight = usableHeight - rightTopHeight;

              return Row(
                children: [
                  SizedBox(
                    width: leftWidth,
                    child: Column(
                      children: [
                        SizedBox(
                          height: leftTopHeight,
                          child: _VotedImageTile(
                            data: leftTop,
                            isSelected: leftTop.option.isChosen,
                            revealProgress: t,
                            onTap: () => widget.onOptionTap(
                              widget.item.options
                                  .indexWhere((e) => e.id == leftTop.option.id),
                            ),
                          ),
                        ),
                        SizedBox(height: 4.h),
                        SizedBox(
                          height: leftBottomHeight,
                          child: _VotedImageTile(
                            data: leftBottom,
                            isSelected: leftBottom.option.isChosen,
                            revealProgress: t,
                            onTap: () => widget.onOptionTap(
                              widget.item.options.indexWhere(
                                      (e) => e.id == leftBottom.option.id),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(width: gap),
                  SizedBox(
                    width: rightWidth,
                    child: Column(
                      children: [
                        SizedBox(
                          height: rightTopHeight,
                          child: _VotedImageTile(
                            data: rightTop,
                            isSelected: rightTop.option.isChosen,
                            revealProgress: t,
                            onTap: () => widget.onOptionTap(
                              widget.item.options
                                  .indexWhere((e) => e.id == rightTop.option.id),
                            ),
                          ),
                        ),
                        SizedBox(height: 4.h),
                        SizedBox(
                          height: rightBottomHeight,
                          child: _VotedImageTile(
                            data: rightBottom,
                            isSelected: rightBottom.option.isChosen,
                            revealProgress: t,
                            onTap: () => widget.onOptionTap(
                              widget.item.options.indexWhere(
                                      (e) => e.id == rightBottom.option.id),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _ImageOptionCard extends StatelessWidget {
  final PollOption option;
  final VoidCallback onTap;

  const _ImageOptionCard({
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
          Image.network(img, fit: BoxFit.cover),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0),
                  Colors.black.withOpacity(0.8),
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

class _RankedOption {
  final PollOption option;
  final double percent;

  _RankedOption({
    required this.option,
    required this.percent,
  });
}

class _VotedImageTile extends StatelessWidget {
  final _RankedOption data;
  final bool isSelected;
  final double revealProgress;
  final VoidCallback onTap;

  const _VotedImageTile({
    required this.data,
    required this.isSelected,
    required this.revealProgress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final img = data.option.imageUrl ?? "";
    final percentText = "${(data.percent * 100).round()}%";

    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6.r),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(img, fit: BoxFit.cover),
            Container(color: Colors.black.withOpacity(0.22)),
            if (isSelected)
              Opacity(
                opacity: revealProgress,
                child: Container(
                  color: gradientPurple.withOpacity(0.28),
                ),
              ),
            Center(
              child: Opacity(
                opacity: revealProgress,
                child: Container(
                  width: 74.r,
                  height: 74.r,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.black.withOpacity(0.35),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    percentText,
                    style: context.bodyMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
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

class _HeaderImage extends StatelessWidget {
  final String? url;

  const _HeaderImage({required this.url});

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) {
      return const SizedBox.shrink();
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(8.r),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Image.network(
          url!,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}

class _ActionsRow extends StatelessWidget {
  final int likes;
  final int comments;
  final bool isReacted;
  final VoidCallback onReactTap;
  final VoidCallback onReactCountTap;
  final VoidCallback onCommentTap;
  final VoidCallback onPollTap;
  final VoidCallback onShareTap;

  const _ActionsRow({
    required this.likes,
    required this.comments,
    required this.isReacted,
    required this.onReactTap,
    required this.onReactCountTap,
    required this.onCommentTap,
    required this.onPollTap,
    required this.onShareTap,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = context.colorScheme.onSurface.withAlpha(180);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _ReactActionIcon(
          isReacted: isReacted,
          label: likes.toString(),
          onTap: onReactTap,
          onCountTap: onReactCountTap,
        ),
        _SvgActionIcon(
          svgPath: 'images/ic_comment.svg',
          label: comments.toString(),
          color: iconColor,
          onTap: onCommentTap,
          onLabelTap: onCommentTap,
        ),
        _SvgActionIcon(
          svgPath: 'images/ic_poll.svg',
          label: '',
          color: iconColor,
          onTap: onPollTap,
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

class _ReactActionIcon extends StatelessWidget {
  final bool isReacted;
  final String label;
  final VoidCallback onTap;
  final VoidCallback onCountTap;

  const _ReactActionIcon({
    required this.isReacted,
    required this.label,
    required this.onTap,
    required this.onCountTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = Colors.red;
    final normalColor = context.colorScheme.onSurface.withAlpha(180);

    return Row(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Icon(
            isReacted ? Icons.favorite : Icons.favorite_border,
            size: 24.r,
            color: isReacted ? activeColor : normalColor,
          ),
        ),
        if (label.isNotEmpty) ...[
          SizedBox(width: 8.w),
          GestureDetector(
            onTap: onCountTap,
            child: Text(label, style: context.bodyMedium),
          ),
        ],
      ],
    );
  }
}

class _SvgActionIcon extends StatelessWidget {
  final String svgPath;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final VoidCallback? onLabelTap;

  const _SvgActionIcon({
    required this.svgPath,
    required this.label,
    required this.color,
    required this.onTap,
    this.onLabelTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          onTap: onTap,
          child: SvgPicture.asset(
            svgPath,
            width: 22.r,
            height: 22.r,
            colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
          ),
        ),
        if (label.isNotEmpty) ...[
          SizedBox(width: 8.w),
          GestureDetector(
            onTap: onLabelTap,
            child: Text(label, style: context.bodyMedium),
          ),
        ],
      ],
    );
  }
}

enum PollType {
  text,
  image,
  imageText,
}

class PollFeedItem {
  final int id;
  final PollType pollType;
  final bool isPollOfDay;
  final String userName;
  final String timeAgo;
  final String question;
  final String hashtag;
  final String? headerImageUrl;
  final String? profileImageUrl;
  final List<PollOption> options;
  int likes;
  int comments;
  bool isVoted;
  bool isReacted;
  final bool isVoteCountNormalized;
  bool isBookmarked;
  bool voteAnonymously;
  List<VoterItem> votePeople;
  List<ReactorItem> reactPeople;
  List<TaggedPersonItem> taggedPeople;
  final int userId;
  final String userHandle;
  final bool isAnonymous;
  final bool isMyPoll;
  final String privacy;
  final bool allowComment;
  final List<PollTopicItem> topics;

  PollFeedItem({
    required this.id,
    required this.pollType,
    this.isPollOfDay = false,
    required this.userName,
    required this.timeAgo,
    required this.question,
    required this.hashtag,
    this.headerImageUrl,
    this.profileImageUrl,
    required this.options,
    required this.likes,
    required this.comments,
    required this.isVoted,
    required this.isReacted,
    this.isVoteCountNormalized = true,
    this.isBookmarked = false,
    this.voteAnonymously = false,
    this.votePeople = const [],
    this.reactPeople = const [],
    this.taggedPeople = const [],
    required this.userId,
    required this.userHandle,
    this.isAnonymous = false,
    this.isMyPoll = false,
    this.privacy = 'everyone',
    required this.allowComment,
    this.topics = const [],
  });

  int get totalVotes {
    return options.fold(0, (sum, option) => sum + option.votes);
  }
}

class PollOption {
  final int id;
  final String title;
  final String? imageUrl;

  bool isChosen;
  int votes;

  PollOption({
    required this.id,
    required this.title,
    this.imageUrl,
    this.isChosen = false,
    this.votes = 0,
  });
}

class TaggedPersonItem {
  final int id;
  final String name;
  final String username;
  final String phone;
  final String profileImageUrl;
  final bool isFollowing;
  final bool isPremium;

  const TaggedPersonItem({
    required this.id,
    required this.name,
    required this.username,
    required this.phone,
    this.profileImageUrl = '',
    this.isFollowing = false,
    this.isPremium = false,
  });
}



class NotificationSinglePollScreen extends StatefulWidget {
  final int pollId;

  const NotificationSinglePollScreen({
    super.key,
    required this.pollId,
  });

  @override
  State<NotificationSinglePollScreen> createState() =>
      _NotificationSinglePollScreenState();
}

class _NotificationSinglePollScreenState
    extends State<NotificationSinglePollScreen> {
  final PageController _pageController = PageController();
  final SecureStorageService _secureStorageService = SecureStorageService();

  final StreamController<int> _commentRefreshController =
  StreamController<int>.broadcast();
  final StreamController<int> _voteRefreshController =
  StreamController<int>.broadcast();

  final Set<int> _openingVoterListOptionIds = <int>{};
  final Set<int> _votingPollIds = <int>{};
  final Set<int> _reactingPollIds = <int>{};

  final PollSyncController pollSyncController = Get.find<PollSyncController>();
  final ProfileController profileController = Get.find<ProfileController>();

  PollFeedItem? _item;
  bool _isLoading = true;
  String? _errorMessage;

  int _currentUserId = 0;

  @override
  void initState() {
    super.initState();

    Future.microtask(() async {
      await profileController.fetchProfile();
      await _loadPoll();
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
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

  Future<void> _loadPoll() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final poll = await _fetchPollById(widget.pollId);

    if (!mounted) return;

    if (poll == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Poll not found';
      });
      return;
    }

    setState(() {
      _item = poll;
      _isLoading = false;
    });

    unawaited(_loadTaggedPeopleForPoll(poll));
  }

  Future<PollFeedItem?> _fetchPollById(int pollId) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/?poll_id=$pollId',
      );

      final client = HttpClient();

      try {
        final request = await client.getUrl(uri);
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        if (response.statusCode < 200 || response.statusCode >= 300) {
          debugPrint('Notification poll fetch failed: '
              '${response.statusCode} $responseBody');
          return null;
        }

        if (responseBody.isEmpty) return null;

        final decoded = jsonDecode(responseBody);

        if (decoded is! Map<String, dynamic>) return null;

        final data = decoded['data'];

        if (data is! Map<String, dynamic>) return null;

        return _mapPollToFeedItem(data);
      } finally {
        client.close(force: true);
      }
    } catch (e) {
      debugPrint('Notification poll fetch error: $e');
      return null;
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
            .map(
              (person) => TaggedPersonItem(
            id: _toInt(person['id']),
            name: (person['name'] ?? '').toString(),
            username: (person['username'] ?? '').toString(),
            phone: (person['phone'] ?? '').toString(),
            profileImageUrl: (person['profile_image'] ?? '').toString(),
            isFollowing: person['is_following'] == true,
            isPremium: person['is_premium'] == true,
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

  Future<void> _loadTaggedPeopleForPoll(PollFeedItem poll) async {
    final taggedPeople = await _getTaggedPeople(pollId: poll.id);

    if (!mounted) return;
    if (_item == null || _item!.id != poll.id) return;

    setState(() {
      _item!.taggedPeople = taggedPeople;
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
    required BuildContext context,
    required PollFeedItem poll,
    required PollOption option,
  }) async {
    final lockKey = option.id;

    if (_openingVoterListOptionIds.contains(lockKey)) return;
    _openingVoterListOptionIds.add(lockKey);

    try {
      List<VoterItem> voters = poll.votePeople;

      if (voters.isEmpty) {
        voters = await _getVotePeople(pollId: poll.id);

        if (!mounted) return;

        setState(() {
          poll.votePeople = voters;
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
            pollId: poll.id,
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

  Future<bool> _submitVote({
    required int pollId,
    required int optionId,
    required bool isAnonymous,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/$pollId/vote/',
      );

      final client = HttpClient();

      try {
        final request = await client.postUrl(uri);
        request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        writeJsonBody(request, 
          jsonEncode({
            "option_id": optionId,
            "is_anonymous": isAnonymous,
          }),
        );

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
    final poll = _item;
    if (poll == null) return;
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

      final Map<int, int> countMap = <int, int>{};

      for (final voter in voters) {
        countMap[voter.optionId] = (countMap[voter.optionId] ?? 0) + 1;
      }

      for (final opt in poll.options) {
        opt.votes = countMap[opt.id] ?? 0;
      }
    });

    pollSyncController.updatePoll(poll);
  }

  Future<bool> _submitReaction({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/$pollId/react/',
      );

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
    final poll = _item;
    if (poll == null) return;
    if (_reactingPollIds.contains(poll.id)) return;

    setState(() {
      _reactingPollIds.add(poll.id);
    });

    // Count before the request: the polls WebSocket can push the new
    // server count while the request is in flight, so don't add on top of it.
    final likesBeforeReact = poll.likes;
    final success = await _submitReaction(pollId: poll.id);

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
      poll.likes = wasReacted ? (likesBeforeReact > 0 ? likesBeforeReact - 1 : 0) : likesBeforeReact + 1;

      poll.reactPeople = [];
      _reactingPollIds.remove(poll.id);
    });

    pollSyncController.updatePoll(poll);
  }

  Future<List<ReactorItem>> _getReactPeople({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/$pollId/react-people/',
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

    pollSyncController.updatePoll(poll);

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

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/$pollId/bookmark/',
      );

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

        writeJsonBody(request, 
          jsonEncode({
            "poll_id": pollId,
          }),
        );

        final response = await request.close();

        return response.statusCode == 204;
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      return false;
    }
  }

  Future<void> _deletePollAndUpdate({
    required PollFeedItem item,
  }) async {
    final success = await _deletePoll(pollId: item.id);

    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to delete poll'),
        ),
      );
      return;
    }

    pollSyncController.removePoll(item.id);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Poll deleted successfully'),
      ),
    );

    Navigator.pop(context);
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

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is bool) return value ? 1 : 0;
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  PollFeedItem _mapPollToFeedItem(
      Map<String, dynamic> json, {
        bool isPollOfDay = false,
      }) {
    final String rawTitle = (json['title'] ?? '').toString().trim();
    final List<dynamic> tagsJson = (json['tags'] as List?) ?? [];
    final List<dynamic> optionsJson = (json['options'] as List?) ?? [];

    final Map<String, dynamic> myReaction =
        (json['my_reaction'] as Map<String, dynamic>?) ?? {};

    final String hashtag = _extractHashtag(rawTitle, tagsJson);
    final String question = _cleanQuestion(rawTitle);
    final String pollTypeRaw = (json['poll_type'] ?? '').toString();
    final String? imageFullUrl = json['image_full_url']?.toString();

    final int votedOptionId = _toInt(myReaction['voted_option_id']);

    return PollFeedItem(
      id: _toInt(json['id']),
      pollType: _mapPollType(
        pollTypeRaw: pollTypeRaw,
        imageFullUrl: imageFullUrl,
        optionsJson: optionsJson,
      ),
      isPollOfDay: isPollOfDay,
      userName: (json['user_info']?['name'] ??
          json['user_info']?['username'] ??
          'Unknown User')
          .toString(),
      timeAgo: _timeAgo(
        DateTime.tryParse((json['created_at'] ?? '').toString()),
      ),
      question: question,
      hashtag: hashtag,
      profileImageUrl: (json['user_info']?['full_image'] ??
          json['user_info']?['profile_image'] ??
          json['user_info']?['image'] ??
          '')
          .toString(),
      headerImageUrl: imageFullUrl,
      options: optionsJson
          .whereType<Map<String, dynamic>>()
          .map(
            (option) => PollOption(
          id: _toInt(option['id']),
          title: (option['title'] ?? '').toString(),
          imageUrl: option['image']?.toString(),
          votes: _toInt(option['vote_count']),
          isChosen: votedOptionId == _toInt(option['id']),
        ),
      )
          .toList(),
      likes: _toInt(json['react_count']),
      comments: _toInt(json['comment_count']),
      isVoted: myReaction['is_voted'] == true,
      isReacted: myReaction['is_reacted'] == true,
      isVoteCountNormalized: true,
      isBookmarked: myReaction['is_bookmarked'] == true ||
          json['is_bookmarked'] == true,
      voteAnonymously: myReaction['voted_is_anonymous'] == true,
      votePeople: const [],
      reactPeople: const [],
      taggedPeople: ((json['tagged_people'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map((person) {
        final userInfo = person['user_info'] as Map<String, dynamic>? ?? {};

        return TaggedPersonItem(
          id: _toInt(userInfo['id'] ?? person['user']),
          name: (userInfo['name'] ?? '').toString(),
          username: (userInfo['username'] ?? person['user_username'] ?? '')
              .toString(),
          phone: '',
          profileImageUrl: (userInfo['profile_image'] ??
              userInfo['full_image'] ??
              userInfo['image'] ??
              '')
              .toString(),
          isFollowing: person['is_following'] == true,
          isPremium: person['is_premium'] == true,
        );
      }).toList(),
      userId: _toInt(json['user_info']?['id'] ?? json['user']),
      userHandle: '@${(json['user_info']?['username'] ?? '').toString()}',
      isAnonymous: json['is_anonymous'] == true,
      isMyPoll: json['is_my_poll'] == true,
      privacy: (json['privacy'] ?? 'everyone').toString(),
      allowComment: json['allow_comment'] == true,
      topics: ((json['topics'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(
            (topic) => PollTopicItem(
          id: _toInt(topic['id']),
          title: (topic['title'] ?? '').toString(),
          image: (topic['image'] ?? '').toString(),
        ),
      )
          .toList(),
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

  @override
  Widget build(BuildContext context) {
    final item = _item;

    return Scaffold(
      backgroundColor: context.themeData.scaffoldBackgroundColor,
      body: Stack(
        children: [
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(),
            )
          else if (_errorMessage != null)
            Center(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 24.w),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: context.bodyMedium,
                    ),
                    SizedBox(height: 12.h),
                    GestureDetector(
                      onTap: _loadPoll,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 18.w,
                          vertical: 10.h,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8.r),
                          gradient: const LinearGradient(
                            colors: [gradientBlue, gradientPurple],
                          ),
                        ),
                        child: Text(
                          'Try again',
                          style: context.bodyMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else if (item == null)
              Center(
                child: Text(
                  'Poll not found',
                  style: context.bodyMedium,
                ),
              )
            else
              GetBuilder<PollSyncController>(
                builder: (_) {
                  final synced = pollSyncController.getUpdatedPoll(item.id);

                  if (synced is PollFeedItem) {
                    _item = synced;
                  }

                  final currentItem = _item!;

                  // The page is a feed card now: place it below the top bar
                  // and let tall (image) polls scroll.
                  return SingleChildScrollView(
                    padding: EdgeInsets.only(
                      top: MediaQuery.of(context).padding.top +
                          _NotificationSinglePollTopBar.fixedHeight,
                      bottom: MediaQuery.of(context).padding.bottom + 16.h,
                    ),
                    child: _PollFullScreenPage(
                    item: currentItem,
                    pollIndex: 0,
                    pageController: _pageController,
                    topBarHeight: _NotificationSinglePollTopBar.fixedHeight,
                    // profileImageUrl: profileController?.fullImageUrl,
                    onVote: (optionIndex) => _vote(optionIndex: optionIndex),
                    onOptionTap: (optionIndex) {
                      if (optionIndex < 0 ||
                          optionIndex >= currentItem.options.length) {
                        return;
                      }

                      _openOptionVoters(
                        context: context,
                        poll: currentItem,
                        option: currentItem.options[optionIndex],
                      );
                    },
                    onReactTap: _toggleReaction,
                    onReactCountTap: () => _openReactorsBottomSheet(
                      context: context,
                      poll: currentItem,
                    ),
                    onCommentTap: () {
                      showCommentsBottomSheet(
                        context,
                        pollId: currentItem.id,
                        allowComment: currentItem.allowComment,
                        profileImageUrl: profileController?.fullImageUrl,
                        liveCommentStream: _commentRefreshController.stream,
                        onCommentCountChanged: (count) {
                          if (!mounted) return;

                          setState(() {
                            currentItem.comments = count;
                          });

                          pollSyncController.updatePoll(currentItem);
                        },
                      );
                    },
                    allPolls: [currentItem],
                    onAnonymousVoteChanged: (value) {
                      setState(() {
                        currentItem.voteAnonymously = value;
                      });
                    },
                    onBookmarkTap: () async {
                      final success = await _toggleBookmark(
                        pollId: currentItem.id,
                      );

                      if (!mounted) return;

                      if (success) {
                        setState(() {
                          currentItem.isBookmarked =
                          !currentItem.isBookmarked;
                        });

                        pollSyncController.updatePoll(currentItem);
                      }
                    },
                    onReportTap: (reason) async {
                      final success = await PollActionsApi.reportPoll(pollId: currentItem.id, reason: reason);

                      if (!mounted) return;

                      if (success) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Poll reported successfully'),
                          ),
                        );
                      }
                    },
                    onShareTap: () => _sharePoll(pollId: currentItem.id),
                    onEditPollTap: () => _openEditPoll(currentItem),
                    onDeletePollTap: () => _deletePollAndUpdate(
                      item: currentItem,
                    ),
                    currentUserId: _currentUserId,
                    isGuestUser: false,
                    onLoginTap: () {},
                  ),
                  );
                },
              ),

          // Paint the status-bar strip too, so scrolled content stays hidden.
          Container(
            color: context.themeData.scaffoldBackgroundColor,
            child: SafeArea(
              bottom: false,
              child: Obx(
                    () => _NotificationSinglePollTopBar(
                  profileImageUrl: profileController?.fullImageUrl,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationSinglePollTopBar extends StatelessWidget {
  static double get fixedHeight => 58.h;

  final String? profileImageUrl;

  const _NotificationSinglePollTopBar({
    required this.profileImageUrl,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = context.themeData.scaffoldBackgroundColor;

    return Container(
      height: fixedHeight,
      decoration: BoxDecoration(
        color: bgColor,
      ),
      child: Column(
        children: [
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 20.r,
                      color: context.colorScheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  Image.asset(
                    Assets.images.logo.path,
                    height: 40.h,
                  ),
                  const Spacer(),
                  CircleAvatar(
                    radius: 20.r,
                    backgroundImage: profileImageUrl != null &&
                        profileImageUrl!.isNotEmpty
                        ? NetworkImage(profileImageUrl!)
                        : AssetImage(Assets.images.dummyProfileImageLogo),
                    /*child: profileImageUrl == null || profileImageUrl!.isEmpty
                        ? const Icon(Icons.person)
                        : null,*/
                  ),
                ],
              ),
            ),
          ),
          Divider(
            color: appDarkBorder.withOpacity(0.5),
            height: 0.5.h,
          ),
        ],
      ),
    );
  }
}