import 'package:davebarzz/services/http_json_body.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/presentation/common_widgets/custom_bottom_navigation_bar.dart';
import 'package:davebarzz/presentation/common_widgets/custom_dialog.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:get/get_navigation/src/extension_navigation.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';
import 'package:get/get_state_manager/src/simple/get_state.dart';
import 'package:share_plus/share_plus.dart';

import '../../config/api_constants.dart';
import '../../data/providers/device_token_provider.dart';
import '../../data/providers/profile_provider.dart';
import '../../data/repositories/device_token_repository_impl.dart';
import '../../data/repositories/profile_repository_impl.dart';
import '../../domain/entities/profile/my_poll_entity.dart';
import '../../domain/usecases/delete_profile_usecase.dart';
import '../../domain/usecases/get_notification_settings_usecase.dart';
import '../../domain/usecases/get_profile_usecase.dart';
import '../../domain/usecases/unregister_device_token_usecase.dart';
import '../../domain/usecases/update_account_privacy_usecase.dart';
import '../../domain/usecases/update_notification_settings_usecase.dart';
import '../../domain/usecases/update_profile_usecase.dart';
import '../../gen/assets.gen.dart';
import '../../services/secure_storage_service.dart';
import '../common_widgets/bottom_nav_controller.dart';
import '../common_widgets/common_widgets.dart';
import '../common_widgets/poll_sync_controller.dart';
import '../common_widgets/user_social_action_helper.dart';
import '../create_poll/binding/create_poll_binding.dart';
import '../create_poll/controller/create_poll_controller.dart';
import '../create_poll/create_image_per_option_poll_screen.dart';
import '../create_poll/create_single_image_poll_screen.dart';
import '../create_poll/create_text_only_poll_screen.dart';
import '../home/binding/other_profile_binding.dart';
import '../home/comments_bottom_sheet.dart';
import '../home/home.dart';
import '../home/hashtag_polls_view.dart';
import '../home/other_profile_view.dart';
import '../home/poll_demographics_ui.dart';
import '../home/poll_options_bottom_sheet.dart';
import '../home/reactors_bottom_sheet.dart';
import '../home/vote_option_voters_view.dart';
import '../create_poll/boost_poll_screen.dart';
import '../create_poll/poll_insights_screen.dart';
import '../sign_in/sign_in.dart';
import 'binding/followers_binding.dart';
import 'binding/following_binding.dart';
import 'binding/my_polls_binding.dart';
import 'controller/followers_controller.dart';
import 'controller/following_controller.dart';
import 'controller/my_polls_controller.dart';
import 'controller/profile_controller.dart';
import 'followers_screen.dart';
import 'following_screen.dart';
import '../../services/poll_actions_api.dart';
import 'package:davebarzz/services/poll_share_tracker.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  ProfileController _initProfileController() {
    if (Get.isRegistered<ProfileController>()) {
      return Get.find<ProfileController>();
    }

    final provider = ProfileProvider(
      secureStorageService: SecureStorageService(),
    );

    final repository = ProfileRepositoryImpl(
      profileProvider: provider,
    );

    return Get.put(
      ProfileController(
        getProfileUseCase: GetProfileUseCase(repository: repository),
        updateProfileUseCase: UpdateProfileUseCase(repository: repository),
        deleteProfileUseCase: DeleteProfileUseCase(repository: repository),
        updateAccountPrivacyUseCase:
        UpdateAccountPrivacyUseCase(repository: repository),
        getNotificationSettingsUseCase:
        GetNotificationSettingsUseCase(repository: repository),
        updateNotificationSettingsUseCase:
        UpdateNotificationSettingsUseCase(repository: repository),
      ),
    );
  }

  Future<bool> _deletePollApi(int pollId) async {
    try {
      final token = await SecureStorageService().getAccessToken();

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

  @override
  Widget build(BuildContext context) {
    FollowersBinding().dependencies();
    FollowingBinding().dependencies();
    MyPollsBinding().dependencies();

    final followersController = Get.find<FollowersController>();
    final followingController = Get.find<FollowingController>();
    final myPollsController = Get.find<MyPollsController>();
    final profileController = _initProfileController();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      profileController.fetchProfile();
      followersController.fetchFollowers();
      followingController.fetchFollowing();

      // My Polls section refresh
      myPollsController.fetchMyPolls();
    });

    return Scaffold(
      endDrawer: Drawer(
        child: Container(
          color: context.colorScheme.surface,
          child: SafeArea(
            top: true,
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Settings & Activity',
                        style: context.headlineMedium?.copyWith(fontSize: 20),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.red),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: ListView(
                      physics: const BouncingScrollPhysics(),
                      children: [
                        buildMenuItem(
                            Icons.person_outline, 'My Profile', 'profile', context),
                        buildMenuItem(Icons.star_outline, 'Choose interests',
                            'interest', context),
                        buildMenuItem(
                            Icons.bookmark_border, 'Save Polls', 'polls', context),
                        buildMenuItem(Icons.history, 'Recent Activity', 'recent',
                            context),
                        buildMenuItem(Icons.settings_outlined, 'Settings',
                            'settings', context),
                        buildMenuItem(Icons.description_outlined,
                            'Terms & Conditions', 'terms', context),
                        buildMenuItem(Icons.verified_user_outlined,
                            'Privacy Policy', 'policy', context),
                        buildMenuItem(Icons.workspace_premium_outlined,
                            'Upgrade Plan', 'plan', context),
                        const SizedBox(height: 10),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.logout, color: Colors.red),
                          title: const Text(
                            'Log Out',
                            style: TextStyle(
                              color: Colors.red,
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          onTap: () async {
                            final result = await showDeleteOrLogoutDialog(
                              logout: true,
                              label: 'Logout',
                              content: 'Are you sure you want to logout?',
                              context: context,
                            );

                            if (result == true) {
                              final secureStorage = SecureStorageService();

                              final unregisterDeviceTokenUseCase =
                              UnregisterDeviceTokenUseCase(
                                repository: DeviceTokenRepositoryImpl(
                                  provider: DeviceTokenProvider(
                                    secureStorageService: secureStorage,
                                  ),
                                ),
                              );

                              try {
                                final token = await FirebaseMessaging.instance.getToken();

                                if (token != null && token.isNotEmpty) {
                                  await unregisterDeviceTokenUseCase(
                                    token: token,
                                  );
                                }
                              } catch (_) {}

                              try {
                                await secureStorage.clearTokens();
                              } catch (_) {}

                              if (!context.mounted) return;

                              Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                                MaterialPageRoute(
                                  builder: (_) => const SignIn(),
                                ),
                                    (route) => false,
                              );
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      appBar: AppBar(
        backgroundColor: context.colorScheme.surface,
        scrolledUnderElevation: 0,
        toolbarHeight: kToolbarHeight + 22.h,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 8.0, top: 12),
          child: Obx(() {
            // final profile = profileController.profile.value;
            final imageUrl = profileController.fullImageUrl;
            // final isPremium = profile?.isPremium == true;

            return Stack(
              children: [
                CircleAvatar(
                  radius: 25.r,
                  backgroundImage: imageUrl.isNotEmpty
                      ? NetworkImage(imageUrl)
                      : AssetImage(Assets.images.dummyProfileImageLogo),
                ),
                /*if (isPremium)
                  Positioned(
                    bottom: 12.h,
                    left: 8.w,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                            colors: [gradientBlue, gradientPurple]),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        "Pro",
                        style: context.bodySmall
                            ?.copyWith(fontSize: 10, color: Colors.white),
                      ),
                    ),
                  )*/
              ],
            );
          }),
        ),
        title: Obx(() {
          final profile = profileController.profile.value;
          final name =
          profile?.name?.isNotEmpty == true ? profile!.name! : "User";
          final username = profile?.username?.isNotEmpty == true
              ? "@${profile!.username!}"
              : "@username";

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  if (profile?.isPremium == true) ...[
                    SizedBox(width: 4.w),
                    premiumVerifiedIcon(size: 16.r),
                  ],
                ],
              ),
              Text(
                username,
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          );
        }),
        actions: [
          Builder(
            builder: (context) => IconButton(
              icon: Icon(
                Icons.menu,
                color: context.colorScheme.onSurface,
              ),
              onPressed: () => Scaffold.of(context).openEndDrawer(),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        // Pull down to reload the profile, counts and my polls.
        onRefresh: () => Future.wait([
          profileController.fetchProfile(),
          followersController.fetchFollowers(),
          followingController.fetchFollowing(),
          myPollsController.fetchMyPolls(),
        ]),
        child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Obx(() {
              final bio = profileController.profile.value?.biodata ?? '';
              return Text(
                bio.isNotEmpty ? bio : "",
                style: context.bodyMedium,
              );
            }),
            const SizedBox(height: 20),
            Row(
              children: [
                Obx(() => buildStatCard(
                  "${profileController.profile.value?.pollCount ?? myPollsController.polls.length}",
                  "Polls",
                      () {},
                  context,
                )),
                horizontalSpace(10),
                Obx(() => buildStatCard(
                  "${profileController.profile.value?.followerCount ?? followersController.followers.length}",
                  "Followers",
                      () {
                    FollowersBinding().dependencies();
                    context.screenPush(const FollowersScreen());
                  },
                  context,
                )),
                horizontalSpace(10),
                Obx(() => buildStatCard(
                  "${profileController.profile.value?.followingCount ?? followingController.following.length}",
                  "Following",
                      () {
                    FollowingBinding().dependencies();
                    context.screenPush(const FollowingScreen());
                  },
                  context,
                )),
              ],
            ),
            const SizedBox(height: 30),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text("All Polls",
                    style: context.headlineMedium?.copyWith(fontSize: 20)),
                GestureDetector(
                  onTapDown: (details) async {
                    final left = details.globalPosition.dx;
                    final top = details.globalPosition.dy;
                    final selected = await showMenu<int>(
                      context: context,
                      color: context.colorScheme.secondaryContainer,
                      position: RelativeRect.fromLTRB(left, top + 15, 15, 0),
                      items: [
                        PopupMenuItem(
                          value: 0,
                          child: Text(
                            'Recent',
                            style: context.bodyMedium?.copyWith(
                              color: context.colorScheme.onSurface.withAlpha(200),
                            ),
                          ),
                        ),
                        PopupMenuItem(
                          value: 1,
                          child: Text(
                            'Only me',
                            style: context.bodyMedium?.copyWith(
                              color: context.colorScheme.onSurface.withAlpha(200),
                            ),
                          ),
                        ),
                        PopupMenuItem(
                          value: 2,
                          child: Text(
                            'Everyone',
                            style: context.bodyMedium?.copyWith(
                              color: context.colorScheme.onSurface.withAlpha(200),
                            ),
                          ),
                        ),
                      ],
                    );

                    if (selected == 0) {
                      myPollsController.setFilter(MyPollFilter.recent);
                    } else if (selected == 1) {
                      myPollsController.setFilter(MyPollFilter.onlyMe);
                    } else if (selected == 2) {
                      myPollsController.setFilter(MyPollFilter.everyone);
                    }
                  },
                  child: shaderMask(child: const Text("Filter")),
                ),
              ],
            ),
            const SizedBox(height: 20),
            GetBuilder<PollSyncController>(
              builder: (_) {
                return Obx(() {
                  if (myPollsController.isLoading.value) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: CircularProgressIndicator(),
                      ),
                    );
                  }

                  final pollSyncController = Get.find<PollSyncController>();

                  final polls = myPollsController.filteredPolls
                      .where((poll) => !pollSyncController.isPollDeleted(poll.id))
                      .toList();

                  if (polls.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        "No polls found",
                        style: context.bodyMedium,
                      ),
                    );
                  }

                  if (myPollsController.errorMessage.value.isNotEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        myPollsController.errorMessage.value,
                        style: context.bodyMedium,
                      ),
                    );
                  }

                  return Column(
                    children: List.generate(
                      polls.length,
                          (index) => Padding(
                        padding: EdgeInsets.only(
                          bottom: index == polls.length - 1 ? 0 : 20.h,
                        ),
                        child: _MyPollCard(
                          poll: polls[index],
                          syncedPoll: pollSyncController.getUpdatedPoll(polls[index].id) as PollFeedItem?,
                          onEditPollTap: () {
                            // TODO: navigate to edit poll screen
                          },
                          onDeletePollTap: () async {
                            final success = await _deletePollApi(polls[index].id);
                            if (!context.mounted || !success) return;

                            final myPollsController = Get.find<MyPollsController>();
                            myPollsController.polls.removeWhere((e) => e.id == polls[index].id);
                            myPollsController.refresh();

                            try {
                              Get.find<PollSyncController>().removePoll(polls[index].id);
                            } catch (_) {}

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Poll deleted successfully')),
                            );
                          },
                        ),
                      ),
                    ),
                  );
                });
              },
            ),
          ],
        ),
      ),
      ),
    );
  }
}

class _MyPollCard extends StatefulWidget {
  final MyPollEntity poll;
  final PollFeedItem? syncedPoll;
  final VoidCallback onEditPollTap;
  final VoidCallback onDeletePollTap;

  const _MyPollCard({
    required this.poll,
    required this.syncedPoll,
    required this.onEditPollTap,
    required this.onDeletePollTap,
  });

  @override
  State<_MyPollCard> createState() => _MyPollCardState();
}

class _MyPollCardState extends State<_MyPollCard> {
  final SecureStorageService _secureStorageService = SecureStorageService();
  final PollSyncController pollSyncController = Get.find();

  final StreamController<int> _commentRefreshController =
  StreamController<int>.broadcast();
  final StreamController<int> _voteRefreshController =
  StreamController<int>.broadcast();

  final Set<String> _openingVoterListOptionIds = <String>{};

  late bool _isReacted;
  late bool _isVoted;
  late bool _isBookmarked;
  late bool _voteAnonymously;
  late int _likes;
  late int _comments;
  late int? _selectedOptionId;

  bool _isVoting = false;
  bool _isReacting = false;
  bool _isBookmarking = false;

  List<VoterItem> _votePeople = const [];
  List<ReactorItem> _reactPeople = const [];
  List<TaggedPersonItem> _taggedPeople = const [];

  @override
  void initState() {
    super.initState();
    _initLocalState();
    _applySyncedPollState();
    unawaited(_loadTaggedPeople());
  }

  @override
  void didUpdateWidget(covariant _MyPollCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.poll.id != widget.poll.id) {
      _initLocalState();
      _votePeople = const [];
      _reactPeople = const [];
      _taggedPeople = const [];
      unawaited(_loadTaggedPeople());
      return;
    }

    if (oldWidget.syncedPoll != widget.syncedPoll) {
      _applySyncedPollState();
    }
  }

  @override
  void dispose() {
    _commentRefreshController.close();
    _voteRefreshController.close();
    super.dispose();
  }

  void _initLocalState() {
    final myReaction = widget.poll.myReaction;
    _isReacted = myReaction['is_reacted'] == true;
    _isVoted = myReaction['is_voted'] == true;
    _isBookmarked = myReaction['is_bookmarked'] == true;
    _voteAnonymously = myReaction['voted_is_anonymous'] == true;

    final votedId = myReaction['voted_option_id'];
    _selectedOptionId = votedId is int ? votedId : int.tryParse('$votedId');

    _likes = widget.poll.reactCount;
    _comments = widget.poll.commentCount;
  }

  void _applySyncedPollState() {
    final synced = widget.syncedPoll;
    if (synced == null) return;

    _isReacted = synced.isReacted;
    _isVoted = synced.isVoted;
    _isBookmarked = synced.isBookmarked;
    _voteAnonymously = synced.voteAnonymously;
    _likes = synced.likes;
    _comments = synced.comments;
    _votePeople = synced.votePeople;
    _reactPeople = synced.reactPeople;
    _taggedPeople = synced.taggedPeople;

    final chosenOption = synced.options
        .where((option) => option.isChosen)
        .cast<PollOption?>()
        .firstOrNull;

    if (chosenOption != null) {
      _selectedOptionId = chosenOption.id;
    }

    for (final syncedOption in synced.options) {
      final index = widget.poll.options.indexWhere(
            (option) => _toInt(option['id']) == syncedOption.id,
      );

      if (index != -1) {
        widget.poll.options[index]['vote_count'] = syncedOption.votes;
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

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  bool get _isOwnerPoll {
    final profileController = Get.find<ProfileController>();
    final currentUserId = _toInt(profileController.profile.value?.id);

    final pollOwnerId = _toInt(
      widget.poll.userInfo['id'] ?? widget.poll.user,
    );

    return currentUserId != 0 && pollOwnerId == currentUserId;
  }

  String? _normalizeImageUrl(dynamic value) {
    final raw = (value ?? '').toString().trim();
    if (raw.isEmpty || raw == 'null') return null;

    if (raw.startsWith('http://') || raw.startsWith('https://')) {
      return raw;
    }

    if (raw.startsWith('/')) {
      return '${ApiConstants.baseUrl}$raw';
    }

    return raw;
  }

  String _timeAgo(String value) {
    final dateTime = DateTime.tryParse(value);
    if (dateTime == null) return '';

    final now = DateTime.now().toUtc();
    final diff = now.difference(dateTime.toUtc());

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m Ago';
    if (diff.inHours < 24) return '${diff.inHours}h Ago';
    if (diff.inDays < 7) return '${diff.inDays}d Ago';
    return '${(diff.inDays / 7).floor()}w Ago';
  }

  String _cleanQuestion(String title) {
    return title
        .replaceAll(RegExp(r'#[\w_]+'), '')
        .replaceAll('\n', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _extractTags() {
    final rawTitleTags = RegExp(r'#[\w_]+')
        .allMatches(widget.poll.title)
        .map((e) => e.group(0) ?? '')
        .where((e) => e.isNotEmpty)
        .toList();

    if (rawTitleTags.isNotEmpty) {
      return rawTitleTags.join(' ');
    }

    final tags = widget.poll.tags
        .map((e) => (e['title'] ?? '').toString().trim())
        .where((e) => e.isNotEmpty)
        .map((e) => e.startsWith('#') ? e : '#$e')
        .toList();

    return tags.join(' ');
  }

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

  int get _totalVotes {
    final total = widget.poll.options.fold<int>(
      0,
          (sum, option) => sum + _toInt(option['vote_count']),
    );
    return total > 0 ? total : widget.poll.voteCount;
  }

  PollType _mapPollType({
    required String pollTypeRaw,
    required String? imageFullUrl,
    required List<dynamic> optionsJson,
  }) {
    if (pollTypeRaw == 'text_only') return PollType.text;
    if (pollTypeRaw == 'multiple_images') return PollType.image;
    if (pollTypeRaw == 'single_image') return PollType.imageText;

    final bool hasOptionImages = optionsJson.any(
          (e) => e is Map<String, dynamic> && e['image'] != null,
    );

    if (hasOptionImages) return PollType.image;
    if (imageFullUrl != null && imageFullUrl.isNotEmpty) {
      return PollType.imageText;
    }

    return PollType.text;
  }

  PollFeedItem _mapMyPollToFeedItem() {
    final poll = widget.poll;
    final userName =
    (poll.userInfo['name'] ?? poll.userInfo['username'] ?? 'Unknown User')
        .toString();
    final profileImage = _normalizeImageUrl(poll.userInfo['profile_image']);
    final tags = _extractTags();
    final headerImage = _normalizeImageUrl(poll.imageFullUrl);

    return PollFeedItem(
      id: poll.id,
      allowComment: poll.allowComment,
      pollType: _mapPollType(
        pollTypeRaw: poll.pollType,
        imageFullUrl: headerImage,
        optionsJson: poll.options,
      ),
      isPollOfDay: false,
      userName: userName,
      timeAgo: _timeAgo(poll.createdAt),
      question: _cleanQuestion(poll.title),
      hashtag: tags,
      headerImageUrl: poll.pollType == 'single_image' ? headerImage : null,
      profileImageUrl: profileImage,
      options: poll.options
          .map(
            (e) => PollOption(
          id: _toInt(e['id']),
          title: (e['title'] ?? '').toString(),
          imageUrl: _normalizeImageUrl(e['image']),
          votes: _toInt(e['vote_count']),
          isChosen: _selectedOptionId == _toInt(e['id']),
        ),
      )
          .toList(),
      likes: _likes,
      comments: _comments,
      isVoted: _isVoted,
      isReacted: _isReacted,
      isVoteCountNormalized: true,
      isBookmarked: _isBookmarked,
      voteAnonymously: _voteAnonymously,
      votePeople: _votePeople,
      reactPeople: _reactPeople,
      taggedPeople: _taggedPeople,
      userId: _toInt(poll.userInfo['id'] ?? poll.user),
      userHandle: '@${(poll.userInfo['username'] ?? '').toString()}',
      isAnonymous: poll.isAnonymous,
      isMyPoll: _isOwnerPoll,
    );
  }



  void _syncCurrentPoll() {
    try {
      pollSyncController.updatePoll(_mapMyPollToFeedItem());
    } catch (_) {}
  }

  void _openEditPoll() {
    final item = _mapMyPollToFeedItem();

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

  Future<bool> _submitVote({
    required int optionId,
  }) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return false;

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/${widget.poll.id}/vote/');
      final client = HttpClient();

      try {
        final request = await client.postUrl(uri);
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
        request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');

        writeJsonBody(request, jsonEncode({
          "option_id": optionId,
          "is_anonymous": _voteAnonymously,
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

  Future<bool> _submitReaction() async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return false;

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/${widget.poll.id}/react/');
      final client = HttpClient();

      try {
        final request = await client.postUrl(uri);
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');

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

  Future<bool> _toggleBookmarkApi() async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return false;

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/${widget.poll.id}/bookmark/');
      final client = HttpClient();

      try {
        final request = await client.postUrl(uri);
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');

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


  Future<void> _sharePoll() async {
    PollShareTracker.record(widget.poll.id);
    final link = 'https://pollableapp.com/poll/${widget.poll.id}';
    await Share.share(
      link,
      subject: 'Check out this poll',
    );
  }

  Future<List<TaggedPersonItem>> _getTaggedPeople({
    required int pollId,
  }) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return [];

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/$pollId/tag-people/');
      final client = HttpClient();

      try {
        final request = await client.getUrl(uri);
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();

        if (response.statusCode < 200 || response.statusCode >= 300) return [];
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
            profileImageUrl: _normalizeImageUrl(
              person['full_image'] ??
                  person['profile_image'] ??
                  person['image'],
            ) ??
                '',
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

  Future<void> _loadTaggedPeople() async {
    final taggedPeople = await _getTaggedPeople(pollId: widget.poll.id);

    if (!mounted) return;

    setState(() {
      _taggedPeople = taggedPeople;
    });

    _syncCurrentPoll();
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
            imageUrl: _normalizeImageUrl(person['image']) ?? '',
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

  Future<List<ReactorItem>> _getReactPeople() async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return [];

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/${widget.poll.id}/react-people/');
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
            imageUrl: _normalizeImageUrl(person['image']) ?? '',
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

  Future<void> _vote(int optionIndex) async {
    if (_isVoted || _isVoting) return;
    if (optionIndex < 0 || optionIndex >= widget.poll.options.length) return;

    final option = widget.poll.options[optionIndex];
    final optionId = _toInt(option['id']);

    setState(() {
      _isVoting = true;
    });

    final success = await _submitVote(optionId: optionId);

    if (!mounted) return;

    if (!success) {
      setState(() {
        _isVoting = false;
      });
      return;
    }

    setState(() {
      _isVoted = true;
      _selectedOptionId = optionId;
      option['vote_count'] = _toInt(option['vote_count']) + 1;
      _isVoting = false;
    });

    final voters = await _getVotePeople(pollId: widget.poll.id);
    if (!mounted) return;

    setState(() {
      _votePeople = voters;

      final countMap = <int, int>{};
      for (final voter in voters) {
        countMap[voter.optionId] = (countMap[voter.optionId] ?? 0) + 1;
      }

      for (final opt in widget.poll.options) {
        opt['vote_count'] = countMap[_toInt(opt['id'])] ?? _toInt(opt['vote_count']);
      }
    });

    _syncCurrentPoll();
    _voteRefreshController.add(widget.poll.id);
  }

  Future<void> _toggleReaction() async {
    if (_isReacting) return;

    setState(() {
      _isReacting = true;
    });

    // Count before the request: the polls WebSocket can push the new
    // server count while the request is in flight, so don't add on top of it.
    final likesBeforeReact = _likes;
    final success = await _submitReaction();

    if (!mounted) return;

    if (!success) {
      setState(() {
        _isReacting = false;
      });
      return;
    }

    setState(() {
      final wasReacted = _isReacted;
      _isReacted = !wasReacted;
      _likes = wasReacted ? (likesBeforeReact > 0 ? likesBeforeReact - 1 : 0) : likesBeforeReact + 1;
      _reactPeople = const [];
      _isReacting = false;
    });

    _syncCurrentPoll();
  }

  Future<void> _toggleBookmark() async {
    if (_isBookmarking) return;

    setState(() {
      _isBookmarking = true;
    });

    final success = await _toggleBookmarkApi();

    if (!mounted) return;

    setState(() {
      _isBookmarking = false;
    });

    if (!success) return;

    setState(() {
      _isBookmarked = !_isBookmarked;
    });

    _syncCurrentPoll();
  }

  Future<void> _openReactors(BuildContext context) async {
    final reactors = await _getReactPeople();

    if (!mounted) return;

    setState(() {
      _reactPeople = reactors;
      _likes = reactors.length;
    });

    _syncCurrentPoll();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ReactorsBottomSheet(
        reactors: reactors,
      ),
    );
  }

  Future<void> _openOptionVoters(
      BuildContext context,
      Map<String, dynamic> option,
      ) async {
    final optionId = _toInt(option['id']);
    final lockKey = '${widget.poll.id}_$optionId';

    if (_openingVoterListOptionIds.contains(lockKey)) return;
    _openingVoterListOptionIds.add(lockKey);

    try {
      List<VoterItem> voters = _votePeople;

      if (voters.isEmpty) {
        voters = await _getVotePeople(pollId: widget.poll.id);
        if (!mounted) return;
        setState(() {
          _votePeople = voters;
        });
      }

      final filtered = voters.where((v) => v.optionId == optionId).toList();

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VoteOptionVotersView(
            optionTitle: (option['title'] ?? '').toString(),
            pollId: widget.poll.id,
            optionId: optionId,
            voters: filtered,
            liveVoteStream: _voteRefreshController.stream,
            fetchVoters: _getVotePeople,
          ),
        ),
      );
    } finally {
      _openingVoterListOptionIds.remove(lockKey);
    }
  }

  void _openHashtag(String hashtag) {
    final query = _normalizeHashtagQuery(hashtag);
    if (query.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => HashtagPollsView(
          hashtag: hashtag,
          allPolls: const [],
          initialQuery: query,
        ),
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

  void _goToTaggedProfile(BuildContext context, TaggedPersonItem person) {
    if (person.id == 0) return;

    final profileController = Get.find<ProfileController>();
    final currentUserId = _toInt(profileController.profile.value?.id);

    if (currentUserId != 0 && person.id == currentUserId) {
      Get.find<BottomNavController>().changeIndex(4);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) {
          OtherProfileBinding().dependencies();
          return OtherProfileView(
            userId: person.id,
            userName: person.name.isNotEmpty ? person.name : person.username,
            userHandle: person.username.startsWith('@')
                ? person.username
                : '@${person.username}',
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

                    final displayName = person.name.isNotEmpty
                        ? person.name
                        : person.username;

                    final displayUsername = person.username.startsWith('@')
                        ? person.username
                        : '@${person.username}';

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

  InlineSpan _buildTaggedTitle(BuildContext context, String userName) {
    final nameStyle = context.labelLarge?.copyWith(
      fontWeight: FontWeight.w700,
    );

    final normalStyle = context.labelMedium?.copyWith(
      fontWeight: FontWeight.w400,
    );

    TextSpan creatorNameSpan() {
      return TextSpan(
        text: userName,
        style: nameStyle,
      );
    }

    if (_taggedPeople.isEmpty) {
      return creatorNameSpan();
    }

    if (_taggedPeople.length == 1) {
      final person1 = _taggedPeople[0];

      return TextSpan(
        children: [
          creatorNameSpan(),
          TextSpan(
            text: ' with ',
            style: normalStyle,
          ),
          TextSpan(
            text: person1.name.isNotEmpty ? person1.name : person1.username,
            style: nameStyle,
            recognizer: TapGestureRecognizer()
              ..onTap = () => _goToTaggedProfile(context, person1),
          ),
        ],
      );
    }

    if (_taggedPeople.length == 2) {
      final person1 = _taggedPeople[0];
      final person2 = _taggedPeople[1];

      return TextSpan(
        children: [
          creatorNameSpan(),
          TextSpan(
            text: ' with ',
            style: normalStyle,
          ),
          TextSpan(
            text: person1.name.isNotEmpty ? person1.name : person1.username,
            style: nameStyle,
            recognizer: TapGestureRecognizer()
              ..onTap = () => _goToTaggedProfile(context, person1),
          ),
          TextSpan(
            text: ' and ',
            style: normalStyle,
          ),
          TextSpan(
            text: person2.name.isNotEmpty ? person2.name : person2.username,
            style: nameStyle,
            recognizer: TapGestureRecognizer()
              ..onTap = () => _goToTaggedProfile(context, person2),
          ),
        ],
      );
    }

    final person1 = _taggedPeople[0];
    final otherPeople = _taggedPeople.sublist(1);
    final otherCount = otherPeople.length;

    return TextSpan(
      children: [
        creatorNameSpan(),
        TextSpan(
          text: ' with ',
          style: normalStyle,
        ),
        TextSpan(
          text: person1.name.isNotEmpty ? person1.name : person1.username,
          style: nameStyle,
          recognizer: TapGestureRecognizer()
            ..onTap = () => _goToTaggedProfile(context, person1),
        ),
        TextSpan(
          text: ' and ',
          style: normalStyle,
        ),
        TextSpan(
          text: '$otherCount other${otherCount > 1 ? 's' : ''}',
          style: nameStyle,
          recognizer: TapGestureRecognizer()
            ..onTap = () => _showOtherTaggedPeoplePopup(context, otherPeople),
        ),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    final poll = widget.poll;
    final userName =
    (poll.userInfo['name'] ?? poll.userInfo['username'] ?? '').toString();
    final profileImage = _normalizeImageUrl(poll.userInfo['profile_image']);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 22.r,
          backgroundImage: profileImage != null ? NetworkImage(profileImage) : AssetImage(Assets.images.dummyProfileImageLogo),
          /*child: profileImage == null
              ? Text(userName.isNotEmpty ? userName[0].toUpperCase() : '?')
              : null,*/
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: _buildTaggedTitle(context, userName),
                softWrap: true,
              ),
              SizedBox(height: 2.h),
              Text(
                _timeAgo(poll.createdAt),
                style: context.bodySmall?.copyWith(
                  color: Colors.grey,
                ),
              ),
            ],
          ),
        ),
        GestureDetector(
          onTap: () => showPollOptionsBottomSheet(
            context,
            item: _mapMyPollToFeedItem(),
            onAnonymousVoteChanged: (value) {
              setState(() {
                _voteAnonymously = value;
              });
              _syncCurrentPoll();
            },
            onBookmarkTap: _toggleBookmark,
            onReportTap: (reason) async {
              final success = await PollActionsApi.reportPoll(pollId: widget.poll.id, reason: reason);
              if (!mounted) return;
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Poll reported successfully')),
                );
              }
            },
            onShareTap: _sharePoll,
            onEditPollTap: _isOwnerPoll ? _openEditPoll : null,
            onDeletePollTap: _isOwnerPoll ? widget.onDeletePollTap : null,
          ),
          child: Icon(
            Icons.more_vert,
            color: context.colorScheme.onSurface.withAlpha(180),
            size: 22.r,
          ),
        ),
      ],
    );
  }

  Widget _buildHashtags(BuildContext context, String tags) {
    final hashtags = _splitHashtags(tags);
    if (hashtags.isEmpty) return const SizedBox.shrink();

    return Wrap(
      spacing: 6.w,
      runSpacing: 4.h,
      children: hashtags
          .map(
            (tag) => GestureDetector(
          onTap: () => _openHashtag(tag),
          child: Text(
            tag,
            style: context.bodyMedium?.copyWith(
              color: gradientBlue,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      )
          .toList(),
    );
  }

  Widget _buildTextOption(BuildContext context, Map<String, dynamic> option) {
    final voteCount = _toInt(option['vote_count']);
    final totalVotes = _totalVotes;
    final percent = totalVotes == 0 ? 0.0 : voteCount / totalVotes;
    final percentText = (percent * 100).round();
    final isSelected = _selectedOptionId == _toInt(option['id']);

    if (!_isVoted) {
      return GestureDetector(
        onTap: () => _vote(widget.poll.options.indexOf(option)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: EdgeInsets.only(bottom: 12.h),
          width: double.infinity,
          constraints: BoxConstraints(minHeight: 50.h),
          decoration: BoxDecoration(
            border: Border.all(color: context.colorScheme.outline.withOpacity(0.7)),
            borderRadius: BorderRadius.circular(12.r),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                (option['title'] ?? '').toString(),
                style: context.bodyLarge,
              ),
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: () => _openOptionVoters(context, option),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: EdgeInsets.only(bottom: 12.h),
        width: double.infinity,
        constraints: BoxConstraints(minHeight: 50.h),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? gradientBlue : context.colorScheme.outline.withOpacity(0.6),
            width: isSelected ? 1.2 : 1,
          ),
          borderRadius: BorderRadius.circular(12.r),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12.r),
          child: Stack(
            children: [
              TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 450),
                curve: Curves.easeInOut,
                tween: Tween<double>(begin: 0, end: percent.clamp(0.0, 1.0)),
                builder: (context, value, child) {
                  return FractionallySizedBox(
                    widthFactor: value,
                    child: Container(
                      constraints: BoxConstraints(minHeight: 50.h),
                      decoration: BoxDecoration(
                        gradient: isSelected
                            ? const LinearGradient(
                          colors: [Color(0xFFBE9DF6), Color(0xFFA5C7F1)],
                        )
                            : null,
                        color: isSelected
                            ? null
                            : context.colorScheme.secondaryContainer,
                      ),
                    ),
                  );
                },
              ),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 12.h),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        (option['title'] ?? '').toString(),
                        style: context.bodyLarge?.copyWith(
                          color: isSelected ? Colors.white : null,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                        ),
                      ),
                    ),
                    Text(
                      '$voteCount votes',
                      style: context.bodySmall?.copyWith(
                        color: isSelected ? Colors.white : null,
                      ),
                    ),
                    SizedBox(width: 10.w),
                    Text(
                      '$percentText%',
                      style: context.bodyMedium?.copyWith(
                        color: isSelected ? Colors.white : null,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageOption(BuildContext context, Map<String, dynamic> option) {
    final totalVotes = _totalVotes;
    final voteCount = _toInt(option['vote_count']);
    final percent = totalVotes == 0 ? 0.0 : voteCount / totalVotes;
    final percentText = (percent * 100).round();
    final image = _normalizeImageUrl(option['image']) ?? '';
    final title = (option['title'] ?? '').toString();
    final isSelected = _selectedOptionId == _toInt(option['id']);

    if (!_isVoted) {
      return GestureDetector(
        onTap: () => _vote(widget.poll.options.indexOf(option)),
        child: buildPollImage('', title, image, context),
      );
    }

    return GestureDetector(
      onTap: () => _openOptionVoters(context, option),
      child: Stack(
        children: [
          buildPollImage('$percentText%', title, image, context),
          if (isSelected)
            Positioned.fill(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(
                    color: gradientBlue,
                    width: 2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPollBody(BuildContext context) {
    final poll = widget.poll;

    if (poll.pollType == 'multiple_images') {
      if (_isVoted) {
        return _buildVotedImagePoll(context);
      }

      return GridView.count(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2,
        mainAxisSpacing: 10.h,
        crossAxisSpacing: 10.w,
        children: poll.options
            .map((option) => _buildImageOption(context, option))
            .toList(),
      );
    }

    if (poll.pollType == 'single_image') {
      final headerImage = _normalizeImageUrl(poll.imageFullUrl);

      return Column(
        children: [
          if (headerImage != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(14.r),
              child: Image.network(
                headerImage,
                width: double.infinity,
                height: 190.h,
                fit: BoxFit.cover,
              ),
            ),
          SizedBox(height: 12.h),
          Column(
            children: poll.options.map((option) => _buildTextOption(context, option)).toList(),
          ),
        ],
      );
    }

    return Column(
      children: poll.options.map((option) => _buildTextOption(context, option)).toList(),
    );
  }

  Widget _buildInsightsAndBoostRow(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () {
            context.screenPush(
              PollInsightsScreen(
                item: _mapMyPollToFeedItem(),
              ),
            );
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
            context.screenPush(
              BoostPollScreen(
                item: _mapMyPollToFeedItem(),
              ),
            );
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
    );
  }

  Widget _buildActionsRow(BuildContext context) {
    final profileImage = _normalizeImageUrl(widget.poll.userInfo['profile_image']) ?? '';

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            GestureDetector(
              onTap: _toggleReaction,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: Icon(
                  _isReacted ? Icons.favorite : Icons.favorite_border,
                  key: ValueKey(_isReacted),
                  size: 24.r,
                  color: _isReacted ? Colors.red : context.colorScheme.onSurface,
                ),
              ),
            ),
            SizedBox(width: 8.w),
            GestureDetector(
              onTap: () => _openReactors(context),
              child: Text(
                '$_likes',
                style: context.bodyMedium,
              ),
            ),
          ],
        ),
        Row(
          children: [
            GestureDetector(
              onTap: () {
                showCommentsBottomSheet(
                  context,
                  pollId: widget.poll.id,
                  allowComment: widget.poll.allowComment,
                  profileImageUrl: profileImage,
                  liveCommentStream: _commentRefreshController.stream,
                  onCommentCountChanged: (count) {
                    if (!mounted) return;
                    setState(() {
                      _comments = count;
                    });
                    _syncCurrentPoll();
                  },
                );
              },
              child: Icon(
                Icons.chat_bubble_outline,
                size: 22.r,
                color: context.colorScheme.onSurface,
              ),
            ),
            SizedBox(width: 8.w),
            Text(
              '$_comments',
              style: context.bodyMedium,
            ),
          ],
        ),
        GestureDetector(
          onTap: () {
            showPollDemographicsBottomSheet(
              context,
              pollId: widget.poll.id,
            );
          },
          child: Icon(
            Icons.poll_outlined,
            size: 22.r,
            color: context.colorScheme.onSurface,
          ),
        ),
        GestureDetector(
          onTap: _toggleBookmark,
          child: Icon(
            _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
            size: 22.r,
            color: _isBookmarked ? gradientBlue : context.colorScheme.onSurface,
          ),
        ),
        GestureDetector(
          onTap: _sharePoll,
          child: Icon(
            Icons.share_outlined,
            size: 22.r,
            color: context.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }

  Widget _buildVotedImageTile(
      BuildContext context,
      _ProfileRankedImageOption data,
      ) {
    final option = data.option;
    final image = _normalizeImageUrl(option['image']) ?? '';
    final title = (option['title'] ?? '').toString();
    final voteCount = _toInt(option['vote_count']);
    final percentText = '${(data.percent * 100).round()}%';
    final isSelected = _selectedOptionId == _toInt(option['id']);

    return GestureDetector(
      onTap: () => _openOptionVoters(context, option),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10.r),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              image,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                color: context.colorScheme.surfaceContainerHighest,
                child: const Icon(Icons.broken_image_outlined),
              ),
            ),
            Container(
              color: Colors.black.withOpacity(0.22),
            ),
            if (isSelected)
              Container(
                color: gradientPurple.withOpacity(0.28),
              ),
            if (isSelected)
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10.r),
                    border: Border.all(
                      color: gradientBlue,
                      width: 2,
                    ),
                  ),
                ),
              ),
            Center(
              child: Container(
                width: 88.r,
                height: 88.r,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withOpacity(0.38),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      percentText,
                      style: context.bodyLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      '($voteCount Votes)',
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
                title,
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

  Widget _buildVotedImagePoll(BuildContext context) {
    final options = widget.poll.options;

    if (options.isEmpty) {
      return const SizedBox.shrink();
    }

    final totalVotes = _totalVotes;

    final rankedOptions = options.map((option) {
      final voteCount = _toInt(option['vote_count']);
      final percent = totalVotes == 0 ? 0.0 : voteCount / totalVotes;

      return _ProfileRankedImageOption(
        option: option,
        percent: percent,
      );
    }).toList();

    int flexFromPercent(double percent) {
      return ((percent * 100).round() + 20).clamp(20, 120);
    }

    if (rankedOptions.length == 1) {
      final first = rankedOptions[0];

      return SizedBox(
        height: 260.h,
        child: _buildVotedImageTile(context, first),
      );
    }

    if (rankedOptions.length == 2) {
      final first = rankedOptions[0];
      final second = rankedOptions[1];

      return SizedBox(
        height: 260.h,
        child: Row(
          children: [
            Expanded(
              flex: flexFromPercent(first.percent),
              child: _buildVotedImageTile(context, first),
            ),
            SizedBox(width: 4.w),
            Expanded(
              flex: flexFromPercent(second.percent),
              child: _buildVotedImageTile(context, second),
            ),
          ],
        ),
      );
    }

    final first = rankedOptions[0];
    final second = rankedOptions.length > 1 ? rankedOptions[1] : rankedOptions[0];
    final third = rankedOptions.length > 2 ? rankedOptions[2] : rankedOptions[0];
    final fourth = rankedOptions.length > 3 ? rankedOptions[3] : rankedOptions[1];

    final leftMax = first.percent > third.percent ? first.percent : third.percent;
    final rightMax = second.percent > fourth.percent ? second.percent : fourth.percent;

    return SizedBox(
      height: 320.h,
      child: Row(
        children: [
          Expanded(
            flex: flexFromPercent(leftMax),
            child: Column(
              children: [
                Expanded(
                  flex: flexFromPercent(first.percent),
                  child: _buildVotedImageTile(context, first),
                ),
                SizedBox(height: 4.h),
                Expanded(
                  flex: flexFromPercent(third.percent),
                  child: _buildVotedImageTile(context, third),
                ),
              ],
            ),
          ),
          SizedBox(width: 4.w),
          Expanded(
            flex: flexFromPercent(rightMax),
            child: Column(
              children: [
                Expanded(
                  flex: flexFromPercent(second.percent),
                  child: _buildVotedImageTile(context, second),
                ),
                SizedBox(height: 4.h),
                Expanded(
                  flex: flexFromPercent(fourth.percent),
                  child: _buildVotedImageTile(context, fourth),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final poll = widget.poll;
    final tags = _extractTags();
    final question = _cleanQuestion(poll.title);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: context.colorScheme.surface,
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(
          color: context.colorScheme.outline.withOpacity(0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context),
          SizedBox(height: 12.h),
          if (question.isNotEmpty)
            Text(
              question,
              style: context.bodyMedium?.copyWith(height: 1.45),
            ),
          if (tags.isNotEmpty) ...[
            SizedBox(height: 6.h),
            _buildHashtags(context, tags),
          ],
          SizedBox(height: 14.h),
          _buildPollBody(context),
          SizedBox(height: 14.h),
          _buildInsightsAndBoostRow(context),
          SizedBox(height: 14.h),
          _buildActionsRow(context),
        ],
      ),
    );
  }
}


class _ProfileRankedImageOption {
  final Map<String, dynamic> option;
  final double percent;

  _ProfileRankedImageOption({
    required this.option,
    required this.percent,
  });
}


Widget premiumVerifiedIcon({
  double? size,
}) {
  return Icon(
    Icons.verified_rounded,
    size: size ?? 18.r,
    color: gradientBlue,
  );
}
