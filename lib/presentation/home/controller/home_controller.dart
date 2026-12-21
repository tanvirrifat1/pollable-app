import 'package:davebarzz/services/app_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../data/models/ads/ad_model.dart';
import '../../../data/models/ads/home_feed_item.dart';
import '../../../data/models/poll/poll_model.dart';
import '../../../data/models/poll/poll_socket_event_model.dart';
import '../../../data/models/profile/profile_response_model.dart';
import '../../../domain/repositories/poll_repository.dart';
import '../../../domain/usecases/get_ads_usecase.dart';
import '../../../domain/usecases/get_poll_feed_usecase.dart';
import '../../../domain/usecases/get_profile_usecase.dart';
import '../../../domain/usecases/record_ad_response_usecase.dart';

class HomeController extends GetxController {
  final PollRepository pollRepository;
  final GetPollFeedUseCase getPollFeedUseCase;
  final GetProfileUseCase getProfileUseCase;
  final GetAdsUseCase getAdsUseCase;
  final RecordAdResponseUseCase recordAdResponseUseCase;

  HomeController({
    required this.pollRepository,
    required this.getPollFeedUseCase,
    required this.getProfileUseCase,
    required this.getAdsUseCase,
    required this.recordAdResponseUseCase,
  });

  final pageController = PageController();

  final polls = <PollModel>[].obs;
  final currentIndex = 0.obs;

  final profile = Rxn<ProfileDataModel>();

  final isLoading = false.obs;
  final isInitialLoading = true.obs;
  final isPaginating = false.obs;
  final hasMore = true.obs;
  final isConnected = false.obs;
  final isPollOfDayInserted = false.obs;

  final isRefreshingFromLastPoll = false.obs;

  static const int limit = 20;
  int offset = 0;

  final ads = <AdModel>[].obs;

  static const int adInterval = 10;

  @override
  void onInit() {
    super.onInit();
    fetchProfile();
    fetchAds();
    connectSocket();
  }

  Future<void> fetchProfile() async {
    try {
      isLoading.value = true;

      final result = await getProfileUseCase.call();
      profile.value = result;
    } catch (e) {
      AppSnackbar.show(
        'Error',
        'Failed to fetch profile',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
      update();
    }
  }

  Future<void> connectSocket() async {
    try {
      isInitialLoading.value = true;

      await pollRepository.connect(
        onEvent: _handleSocketEvent,
        onError: (error) {
          isInitialLoading.value = false;
          isPaginating.value = false;
          isConnected.value = false;
        },
        onDone: () {
          isInitialLoading.value = false;
          isPaginating.value = false;
          isConnected.value = false;
        },
      );

      isConnected.value = true;
      getFeed();
    } catch (_) {
      isInitialLoading.value = false;
      isPaginating.value = false;
      isConnected.value = false;
    }
  }

  Future<void> refreshFeedOnLastPollOverscroll() async {
    if (isRefreshingFromLastPoll.value || isInitialLoading.value) return;

    try {
      isRefreshingFromLastPoll.value = true;
      isPaginating.value = true;

      offset = 0;
      hasMore.value = true;

      getPollFeedUseCase(
        limit: limit,
        offset: 0,
      );
    } finally {
      Future.delayed(const Duration(milliseconds: 800), () {
        if (!isClosed) {
          isRefreshingFromLastPoll.value = false;
        }
      });
    }
  }

  void _handleSocketEvent(PollSocketEventModel event) {
    if (event.isPollOfDay && event.pollOfDay != null) {
      final pollOfDay = event.pollOfDay!.poll;
      final existingIndex = polls.indexWhere((e) => e.id == pollOfDay.id);

      if (existingIndex >= 0) {
        polls[existingIndex] = pollOfDay;
      } else if (!isPollOfDayInserted.value) {
        polls.insert(0, pollOfDay);
        isPollOfDayInserted.value = true;
      }

      polls.refresh();
      return;
    }

    if (event.isFeed && event.feed != null) {
      if (event.feed!.offset == 0) {
        final pollOfDayItems = isPollOfDayInserted.value && polls.isNotEmpty
            ? [polls.first]
            : <PollModel>[];

        polls.assignAll(pollOfDayItems);
      }

      for (final incomingPoll in event.feed!.polls) {
        final existingIndex = polls.indexWhere((e) => e.id == incomingPoll.id);

        if (existingIndex >= 0) {
          polls[existingIndex] = incomingPoll;
        } else {
          polls.add(incomingPoll);
        }
      }

      hasMore.value = event.feed!.hasMore;
      isInitialLoading.value = false;
      isPaginating.value = false;
      isRefreshingFromLastPoll.value = false;
      polls.refresh();
    }
  }

  void getFeed() {
    if (!hasMore.value && offset != 0) return;

    if (offset == 0) {
      isInitialLoading.value = true;
    } else {
      isPaginating.value = true;
    }

    getPollFeedUseCase(
      limit: limit,
      offset: offset,
    );
  }

  void onPageChanged(int index) {
    currentIndex.value = index;

    if (polls.isEmpty) return;
    if (isPaginating.value || isInitialLoading.value || !hasMore.value) return;

    final items = feedItems;

    if (items.isEmpty) return;

    if (index >= items.length - 4) {
      offset += limit;
      getFeed();
    }
  }

  Future<void> fetchAds() async {
    try {
      final result = await getAdsUseCase.call();
      ads.assignAll(result);
    } catch (_) {
      ads.clear();
    }
  }

  List<HomeFeedItem> get feedItems {
    final items = <HomeFeedItem>[];

    if (polls.isEmpty) return items;

    int adSlotIndex = 0;

    for (int i = 0; i < polls.length; i++) {
      items.add(
        HomeFeedItem.poll(
          poll: polls[i],
          pollIndex: i,
        ),
      );

      final shouldInsertAd = (i + 1) % adInterval == 0;

      if (shouldInsertAd && ads.isNotEmpty) {
        final ad = ads[adSlotIndex % ads.length];

        items.add(
          HomeFeedItem.ad(
            ad: ad,
          ),
        );

        adSlotIndex++;
      }
    }

    return items;
  }

  int getPollIndexFromFeedIndex(int feedIndex) {
    final items = feedItems;

    if (feedIndex < 0 || feedIndex >= items.length) {
      return -1;
    }

    final item = items[feedIndex];

    if (!item.isPoll) {
      return -1;
    }

    return item.pollIndex;
  }

  Future<void> openAd({
    required AdModel ad,
  }) async {
    final link = ad.linkUrl.trim();

    try {
      await recordAdResponseUseCase.call(adId: ad.id);
    } catch (_) {}

    if (link.isEmpty) return;

    final uri = Uri.tryParse(link);

    if (uri == null) return;

    await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
  }

  Future<String?> vote({
    required int pollIndex,
    required int optionIndex,
  }) async {
    final realPollIndex = getPollIndexFromFeedIndex(pollIndex);

    if (realPollIndex < 0 || realPollIndex >= polls.length) return null;

    final poll = polls[realPollIndex];

    if (poll.isVoted) {
      return 'You have already voted on this poll';
    }

    if (optionIndex < 0 || optionIndex >= poll.options.length) return null;

    final option = poll.options[optionIndex];

    try {
      await pollRepository.votePoll(
        pollId: poll.id,
        optionId: option.id,
        isAnonymous: poll.voteAnonymously,
      );

      if (poll.pollType == PollType.image && !poll.isVoteCountNormalized) {
        const scale = 100;
        for (final item in poll.options) {
          item.voteCount = item.voteCount * scale;
        }
        poll.isVoteCountNormalized = true;
      }

      for (final item in poll.options) {
        item.isChosen = false;
      }

      option.isChosen = true;
      option.voteCount += 1;
      poll.isVoted = true;
      polls.refresh();

      refreshFeedFromStart();

      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> toggleReaction({
    required int pollIndex,
  }) async {
    final realPollIndex = getPollIndexFromFeedIndex(pollIndex);
    if (realPollIndex < 0 || realPollIndex >= polls.length) return null;

    final poll = polls[realPollIndex];

    final oldIsReacted = poll.isReacted;
    final oldCount = poll.reactCount;

    poll.isReacted = !poll.isReacted;
    poll.reactCount = poll.isReacted
        ? poll.reactCount + 1
        : (poll.reactCount > 0 ? poll.reactCount - 1 : 0);

    polls.refresh();

    try {
      await pollRepository.reactPoll(pollId: poll.id);

      refreshFeedFromStart();

      return null;
    } catch (e) {
      poll.isReacted = oldIsReacted;
      poll.reactCount = oldCount;
      polls.refresh();
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> toggleBookmark({
    required int pollIndex,
  }) async {
    final realPollIndex = getPollIndexFromFeedIndex(pollIndex);
    if (realPollIndex < 0 || realPollIndex >= polls.length) return null;

    final poll = polls[realPollIndex];
    final oldIsBookmarked = poll.isBookmarked;

    poll.isBookmarked = !poll.isBookmarked;
    polls.refresh();

    try {
      await pollRepository.bookmarkPoll(pollId: poll.id);

      refreshFeedFromStart();

      return null;
    } catch (e) {
      poll.isBookmarked = oldIsBookmarked;
      polls.refresh();
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> reportPoll({
    required int pollIndex,
    required String reason,
  }) async {
    final realPollIndex = getPollIndexFromFeedIndex(pollIndex);
    if (realPollIndex < 0 || realPollIndex >= polls.length) return null;

    final trimmedReason = reason.trim();

    if (trimmedReason.isEmpty) {
      return 'Please enter a reason';
    }

    try {
      final message = await pollRepository.reportPoll(
        pollId: polls[realPollIndex].id,
        reason: trimmedReason,
      );
      return message;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  void refreshFeedFromStart() {
    offset = 0;
    hasMore.value = true;
    getPollFeedUseCase(
      limit: limit,
      offset: 0,
    );
  }

  void setVoteAnonymously({
    required int pollIndex,
    required bool value,
  }) {
    final realPollIndex = getPollIndexFromFeedIndex(pollIndex);
    if (realPollIndex < 0 || realPollIndex >= polls.length) return;

    polls[realPollIndex].voteAnonymously = value;
    polls.refresh();
  }

  @override
  void onClose() {
    pageController.dispose();
    pollRepository.disconnect();
    super.onClose();
  }
}