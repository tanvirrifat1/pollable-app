import 'package:davebarzz/services/http_json_body.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/presentation/home/poll_demographics_ui.dart';
import 'package:davebarzz/presentation/home/poll_options_bottom_sheet.dart';
import 'package:davebarzz/presentation/home/reactors_bottom_sheet.dart';
import 'package:davebarzz/presentation/home/vote_option_voters_view.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';
import 'package:text_gradiate/text_gradiate.dart';

import '../../config/api_constants.dart';
import '../../config/utils.dart';
import '../../domain/entities/other_profile/other_user_poll_entity.dart';
import '../../domain/usecases/other_profile/get_other_user_polls_usecase.dart';
import '../../domain/usecases/other_profile/get_other_user_profile_usecase.dart';
import '../../domain/usecases/social/accept_follow_request_usecase.dart';
import '../../domain/usecases/social/follow_user_usecase.dart';
import '../../domain/usecases/social/unfollow_user_usecase.dart';
import '../../gen/assets.gen.dart';
import '../../services/secure_storage_service.dart';
import '../common_widgets/binding/social_follow_binding.dart';
import '../common_widgets/bottom_nav_controller.dart';
import '../common_widgets/common_widgets.dart';
import '../common_widgets/poll_sync_controller.dart';
import '../common_widgets/user_social_action_helper.dart';
import '../message_screen/bindings/message_binding.dart';
import '../message_screen/chat_screen.dart';
import '../message_screen/controller/message_controller.dart';
import '../message_screen/message_request_screen.dart';
import '../profile_section/binding/followers_binding.dart';
import '../profile_section/binding/following_binding.dart';
import '../profile_section/controller/profile_controller.dart';
import '../profile_section/followers_screen.dart';
import '../profile_section/following_screen.dart';
import 'binding/other_profile_binding.dart';
import 'comments_bottom_sheet.dart';
import 'controller/other_profile_controller.dart';
import 'home.dart';
import '../../services/poll_actions_api.dart';
import 'package:davebarzz/services/poll_share_tracker.dart';
import '../common_widgets/inner_nav_frame.dart';

class OtherProfileView extends StatefulWidget {
  final int userId;
  final String userName;
  final String userHandle;
  final String profileImageUrl;
  final int? followRequestRelationshipId;

  const OtherProfileView({
    super.key,
    required this.userId,
    required this.userName,
    required this.userHandle,
    required this.profileImageUrl,
    this.followRequestRelationshipId,
  });

  @override
  State<OtherProfileView> createState() => _OtherProfileViewState();
}

class _OtherProfileViewState extends State<OtherProfileView> {
  late final OtherProfileController controller;
  late final String controllerTag;
  late final FollowUserUseCase followUserUseCase;
  late final UnfollowUserUseCase unfollowUserUseCase;
  late final AcceptFollowRequestUseCase acceptFollowRequestUseCase;
  final RxBool isFollowLoading = false.obs;
  final RxBool isAcceptingFollowRequest = false.obs;
  final RxBool hasAcceptedFollowRequest = false.obs;
  final RxBool hasRequestedFollow = false.obs;
  final RxBool shouldIgnoreFollowRequestRelationship = false.obs;

  bool _hasValidPendingIncomingFollowRequest(dynamic profile) {
    final relationshipId = widget.followRequestRelationshipId;

    return relationshipId != null &&
        relationshipId != 0 &&
        !shouldIgnoreFollowRequestRelationship.value &&
        !hasAcceptedFollowRequest.value &&
        !profile.isFollowing &&
        !profile.followsMe;
  }

  Future<void> _toggleFollow() async {
    final profile = controller.profile.value;
    if (profile == null || isFollowLoading.value) return;

    final relationshipId = widget.followRequestRelationshipId;

    if (_hasValidPendingIncomingFollowRequest(profile)) {
      try {
        isAcceptingFollowRequest.value = true;
        isFollowLoading.value = true;

        final success = await acceptFollowRequestUseCase(
          relationshipId: relationshipId!,
        );

        if (!mounted) return;

        if (!success) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to accept follow request'),
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }

        hasAcceptedFollowRequest.value = true;

        if (profile.isPrivate) {
          await followUserUseCase(userId: widget.userId);
          hasRequestedFollow.value = true;
        }

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              profile.isPrivate
                  ? 'Follow request accepted and request sent back'
                  : 'Follow request accepted',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );

        await controller.loadOtherUserProfile(userId: widget.userId);

        final updatedProfile = controller.profile.value;

        if (updatedProfile?.isFollowing == true) {
          hasRequestedFollow.value = false;
        }

        if (updatedProfile?.followsMe == true) {
          hasAcceptedFollowRequest.value = true;
          shouldIgnoreFollowRequestRelationship.value = true;
        }

        return;
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to accept follow request'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } finally {
        isAcceptingFollowRequest.value = false;
        isFollowLoading.value = false;
      }

      return;
    }

    final wasFollowing = profile.isFollowing;
    final wasRequested = hasRequestedFollow.value;

    try {
      isFollowLoading.value = true;

      if (wasFollowing || wasRequested) {
        await unfollowUserUseCase(userId: widget.userId);
        hasRequestedFollow.value = false;
        shouldIgnoreFollowRequestRelationship.value = true;
      } else {
        await followUserUseCase(userId: widget.userId);

        if (profile.isPrivate) {
          hasRequestedFollow.value = true;
        }
      }

      await controller.loadOtherUserProfile(userId: widget.userId);

      final updatedProfile = controller.profile.value;

      if (updatedProfile?.isFollowing == true) {
        hasRequestedFollow.value = false;
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              wasFollowing || wasRequested
                  ? 'Failed to unfollow user'
                  : 'Failed to follow user',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      isFollowLoading.value = false;
    }
  }

  @override
  void initState() {
    super.initState();
    controllerTag = 'other_profile_${widget.userId}_${UniqueKey()}';

    controller = Get.put(
      OtherProfileController(
        getOtherUserProfileUsecase: Get.find<GetOtherUserProfileUsecase>(),
        getOtherUserPollsUsecase: Get.find<GetOtherUserPollsUsecase>(),
      ),
      tag: controllerTag,
    );

    SocialFollowBinding().dependencies();
    followUserUseCase = Get.find<FollowUserUseCase>();
    unfollowUserUseCase = Get.find<UnfollowUserUseCase>();
    acceptFollowRequestUseCase = Get.find<AcceptFollowRequestUseCase>();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await controller.loadOtherUserProfile(userId: widget.userId);

      final loadedProfile = controller.profile.value;

      if (loadedProfile?.followsMe == true) {
        hasAcceptedFollowRequest.value = true;
        shouldIgnoreFollowRequestRelationship.value = true;
      }

      if (loadedProfile?.isFollowing == true) {
        hasRequestedFollow.value = false;
      }
    });
  }

  @override
  void dispose() {
    if (Get.isRegistered<OtherProfileController>(tag: controllerTag)) {
      Get.delete<OtherProfileController>(tag: controllerTag);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.themeData.brightness == Brightness.dark;
    final onSurface = context.colorScheme.onSurface;
    final scaffoldBg = context.themeData.scaffoldBackgroundColor;

    return InnerNavFrame(
      child: Scaffold(
        backgroundColor: scaffoldBg,
        body: SafeArea(
          child: SingleChildScrollView(
            // physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: 20.w),
            child: Obx(() {
              if (controller.isLoading.value) {
                return SizedBox(
                  height: MediaQuery.of(context).size.height * 0.7,
                  child: const Center(
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              if (controller.errorMessage.value.isNotEmpty) {
                return SizedBox(
                  height: MediaQuery.of(context).size.height * 0.7,
                  child: Center(
                    child: Text(controller.errorMessage.value),
                  ),
                );
              }

              final profile = controller.profile.value;
              if (profile == null) {
                return const SizedBox.shrink();
              }

              final displayImageUrl =
              profile.fullImage.isNotEmpty ? profile.fullImage : widget.profileImageUrl;
              final displayUserHandle =
              profile.username.isNotEmpty ? '@${profile.username}' : widget.userHandle;
              final displayUserName =
              profile.name.isNotEmpty ? profile.name : widget.userName;
              final displayBio = profile.biodata.isNotEmpty ? profile.biodata : '';
              final bool shouldHidePrivateContent =
                  profile.isPrivate && !profile.isFollowing;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: 12.h),

                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Icon(
                          Icons.arrow_back_ios_new_rounded,
                          size: 20.r,
                          color: onSurface,
                        ),
                      ),
                      SizedBox(width: 14.w),
                      Text(
                        displayUserHandle,
                        style: ContextExtension(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),

                  SizedBox(height: 24.h),

                  Row(
                    children: [
                      CircleAvatar(
                        radius: 36.r,
                        backgroundImage:
                        displayImageUrl.isNotEmpty ? NetworkImage(displayImageUrl) : AssetImage(Assets.images.dummyProfileImageLogo),
                        /*child: displayImageUrl.isEmpty
                            ? Text(
                          displayUserName.isNotEmpty
                              ? displayUserName[0].toUpperCase()
                              : '?',
                        )
                            : null,*/
                      ),
                      SizedBox(width: 24.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    displayUserName,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: ContextExtension(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                if (profile.isPremium == true) ...[
                                  SizedBox(width: 6.w),
                                  premiumVerifiedIcon(size: 20.r),
                                ],
                              ],
                            ),
                            Text(
                              displayUserHandle,
                              style: ContextExtension(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 24.h),

                  Text(
                    displayBio,
                    style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                      height: 1.3,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 20),

                  Row(
                    children: [
                      buildStatCard(
                        profile.pollCount.toString(),
                        "Polls",
                            () {},
                        context,
                      ),
                      horizontalSpace(10),
                      buildStatCard(
                        profile.followerCount.toString(),
                        "Followers",
                            () {
                          if (shouldHidePrivateContent) return;
                          FollowersBinding().dependencies();
                          context.screenPush(FollowersScreen(userId: widget.userId));
                        },
                        context,
                      ),
                      horizontalSpace(10),
                      buildStatCard(
                        profile.followingCount.toString(),
                        "Following",
                            () {
                          if (shouldHidePrivateContent) return;
                          FollowingBinding().dependencies();
                          context.screenPush(FollowingScreen(userId: widget.userId));
                        },
                        context,
                      ),
                    ],
                  ),

                  SizedBox(height: 20.h),

                  Row(
                    children: [
                      Expanded(
                        child: Obx(() {
                          final currentProfile = controller.profile.value;
                          final isFollowing = currentProfile?.isFollowing ?? false;

                          final hasPendingFollowRequest = currentProfile == null
                              ? false
                              : _hasValidPendingIncomingFollowRequest(currentProfile);

                          final buttonText = isFollowing
                              ? 'Following'
                              : hasPendingFollowRequest
                              ? 'Accept Follow Request'
                              : hasRequestedFollow.value
                              ? 'Requested'
                              : 'Follow';

                          return GestureDetector(
                            onTap: _toggleFollow,
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 10.w,
                                vertical: 13.h,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(6.r),
                                gradient: hasRequestedFollow.value
                                    ? null
                                    : const LinearGradient(
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                  colors: [gradientBlue, gradientPurple],
                                ),
                                color: hasRequestedFollow.value
                                    ? context.colorScheme.surfaceContainerHighest
                                    : null,
                                border: hasRequestedFollow.value
                                    ? Border.all(
                                  color: context.colorScheme.outline,
                                )
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: isFollowLoading.value
                                  ? SizedBox(
                                width: 18.r,
                                height: 18.r,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: appDarkTextPrimary,
                                ),
                              )
                                  : Text(
                                buttonText,
                                style: ContextExtension(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(
                                  color: hasRequestedFollow.value
                                      ? context.colorScheme.onSurface
                                      : appDarkTextPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: GestureDetector(
                          onTap: () async {
                            MessageBinding().dependencies();
                            final messageController = Get.find<MessageController>();

                            final result = await messageController.openConversationFromProfile(
                              userId: widget.userId,
                              name: displayUserName,
                              username: displayUserHandle,
                              image: displayImageUrl,
                            );

                            if (!mounted) return;

                            if (result == ProfileMessageOpenType.messageRequest) {
                              context.screenPush(
                                MessageRequestScreen(
                                  request: messageController.selectedMessageRequest.value,
                                ),
                              );
                            } else {
                              context.screenPush(const ChatScreen());
                            }
                          },
                          child: Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: 10.w,
                              vertical: 13.h,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(6.r),
                              color: isDark
                                  ? const Color(0xFF0D2141)
                                  : const Color(0xFFE8EDF7),
                            ),
                            alignment: Alignment.center,
                            child: TextGradiate(
                              text: Text(
                                'Message',
                                style: ContextExtension(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w500),
                              ),
                              colors: const [gradientBlue, gradientPurple],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: 20.h),

                  Text(
                    'All Polls',
                    style: ContextExtension(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),

                  SizedBox(height: 8.h),

                  if (shouldHidePrivateContent)
                    const _PrivatePollsSection()
                  else if (controller.polls.isEmpty)
                    Padding(
                      padding: EdgeInsets.only(top: 24.h, bottom: 12.h),
                      child: Center(
                        child: Text(
                          '$displayUserName has not posted any poll yet',
                          style: ContextExtension(context).textTheme.bodyMedium,
                        ),
                      ),
                    )
                  else
                    GetBuilder<PollSyncController>(
                      builder: (pollSyncController) {
                        final polls = controller.polls
                            .where((poll) => !pollSyncController.isPollDeleted(poll.id))
                            .toList();

                        if (polls.isEmpty) {
                          return Padding(
                            padding: EdgeInsets.only(top: 24.h, bottom: 12.h),
                            child: Center(
                              child: Text(
                                '$displayUserName has not posted any poll yet',
                                style: ContextExtension(context).textTheme.bodyMedium,
                              ),
                            ),
                          );
                        }

                        return Column(
                          children: polls
                              .map(
                                (poll) => _ProfilePollCard(
                              userName: poll.userName,
                              userHandle: displayUserHandle,
                              profileImageUrl: poll.userProfileImage,
                              poll: poll,
                              syncedPoll: pollSyncController.getUpdatedPoll(poll.id) as PollFeedItem?,
                              isUserFollowing: profile.isFollowing,
                              onToggleUserFollow: _toggleFollow,
                            ),
                          )
                              .toList(),
                        );
                      },
                    ),

                  SizedBox(height: 24.h),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _ProfileCountItem extends StatelessWidget {
  final String label;
  final String value;

  const _ProfileCountItem({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: ContextExtension(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            height: 1.3.h,
          ),
        ),
        SizedBox(height: 6.h),
        Text(
          label,
          style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w400,
            height: 1.3.h,
          ),
        ),
      ],
    );
  }
}

class _PrivatePollsSection extends StatelessWidget {
  const _PrivatePollsSection();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: 28.h, bottom: 24.h),
      child: Center(
        child: Column(
          children: [
            Container(
              width: 72.r,
              height: 72.r,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: context.colorScheme.outline,
                  width: 1.4,
                ),
              ),
              child: Icon(
                Icons.lock_outline_rounded,
                size: 34.r,
                color: context.colorScheme.onSurface,
              ),
            ),
            SizedBox(height: 16.h),
            Text(
              'This account is private',
              style: ContextExtension(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 8.h),
            Text(
              'Follow this account to see their polls.',
              style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfilePollCard extends StatefulWidget {
  final String userName;
  final String userHandle;
  final String profileImageUrl;
  final OtherUserPollEntity poll;
  final PollFeedItem? syncedPoll;
  final bool isUserFollowing;
  final VoidCallback onToggleUserFollow;

  const _ProfilePollCard({
    required this.userName,
    required this.userHandle,
    required this.profileImageUrl,
    required this.poll,
    required this.syncedPoll,
    required this.isUserFollowing,
    required this.onToggleUserFollow,
  });

  @override
  State<_ProfilePollCard> createState() => _ProfilePollCardState();
}

class _ProfilePollCardState extends State<_ProfilePollCard> {
  final SecureStorageService _secureStorageService = SecureStorageService();
  final PollSyncController pollSyncController = Get.find();

  late bool _isReacted;
  late bool _isVoted;
  late int _likes;
  late int _comments;
  late int? _selectedOptionId;
  late Map<int, int> _localVoteCounts;

  late bool _isBookmarked;
  bool _voteAnonymously = false;
  List<ReactorItem> _reactPeople = const [];
  List<VoterItem> _votePeople = const [];
  List<TaggedPersonItem> _taggedPeople = const [];
  bool _isLoadingTaggedPeople = false;
  bool _isOpeningVoters = false;
  bool _isVoting = false;
  bool _isReacting = false;
  bool _isBookmarking = false;

  final StreamController<int> _commentRefreshController =
  StreamController<int>.broadcast();
  final StreamController<int> _voteRefreshController =
  StreamController<int>.broadcast();

  @override
  void initState() {
    super.initState();
    _initLocalStateFromPoll();
    _applySyncedPollState();
    unawaited(_loadTaggedPeople());
  }

  @override
  void didUpdateWidget(covariant _ProfilePollCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.poll.id != widget.poll.id) {
      _initLocalStateFromPoll();
      _votePeople = const [];
      _reactPeople = const [];
      _taggedPeople = const [];
      _applySyncedPollState();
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

  void _initLocalStateFromPoll() {
    final reaction = widget.poll.myReaction;

    _isReacted = reaction.isReacted;
    _isVoted = reaction.isVoted;
    _isBookmarked = reaction.isBookmarked;
    _voteAnonymously = reaction.votedIsAnonymous;
    _selectedOptionId = reaction.votedOptionId;

    _likes = widget.poll.reactCount;
    _comments = widget.poll.commentCount;

    _localVoteCounts = {
      for (final option in widget.poll.options) option.id: option.voteCount,
    };
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  void _applySyncedPollState() {
    final updated = widget.syncedPoll ?? pollSyncController.getUpdatedPoll(widget.poll.id);

    if (updated is! PollFeedItem) return;

    _isReacted = updated.isReacted;
    _isBookmarked = updated.isBookmarked;
    _voteAnonymously = updated.voteAnonymously;
    _likes = updated.likes;
    _comments = updated.comments;
    _votePeople = updated.votePeople;
    _reactPeople = updated.reactPeople;

    if (updated.taggedPeople.isNotEmpty) {
      _taggedPeople = updated.taggedPeople;
    }

    if (updated.isVoted || _isVoted) {
      _isVoted = true;
    }

    for (final option in updated.options) {
      if (option.isChosen) {
        _selectedOptionId = option.id;
        _isVoted = true;
      }

      _localVoteCounts[option.id] = option.votes;
    }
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
      Navigator.pop(context);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) {
          OtherProfileBinding().dependencies();
          return OtherProfileView(
            userId: person.id,
            userName: _displayName(person),
            userHandle: _displayUsername(person),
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
          constraints: BoxConstraints(maxHeight: 420.h),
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

  InlineSpan _buildTaggedTitle(BuildContext context, String pollOwnerName) {
    final nameStyle = context.labelLarge?.copyWith(
      fontWeight: FontWeight.w700,
    );

    final normalStyle = context.labelMedium?.copyWith(
      fontWeight: FontWeight.w400,
    );

    TextSpan creatorNameSpan() {
      return TextSpan(
        text: pollOwnerName,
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
          TextSpan(text: ' with ', style: normalStyle),
          TextSpan(
            text: _displayName(person1),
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
          TextSpan(text: ' with ', style: normalStyle),
          TextSpan(
            text: _displayName(person1),
            style: nameStyle,
            recognizer: TapGestureRecognizer()
              ..onTap = () => _goToTaggedProfile(context, person1),
          ),
          TextSpan(text: ' and ', style: normalStyle),
          TextSpan(
            text: _displayName(person2),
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
        TextSpan(text: ' with ', style: normalStyle),
        TextSpan(
          text: _displayName(person1),
          style: nameStyle,
          recognizer: TapGestureRecognizer()
            ..onTap = () => _goToTaggedProfile(context, person1),
        ),
        TextSpan(text: ' and ', style: normalStyle),
        TextSpan(
          text: '$otherCount other${otherCount > 1 ? 's' : ''}',
          style: nameStyle,
          recognizer: TapGestureRecognizer()
            ..onTap = () => _showOtherTaggedPeoplePopup(context, otherPeople),
        ),
      ],
    );
  }

  Future<List<VoterItem>> _getVotePeopleForView({
    required int pollId,
  }) async {
    return _getVotePeople();
  }

  Future<List<ReactorItem>> _getReactPeople() async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return [];

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/${widget.poll.id}/react-people/',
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

  Future<void> _openReactorsBottomSheet() async {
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

  Future<void> _openOptionVoters(BuildContext context, int optionIndex) async {
    if (!_isVoted) return;
    if (_isOpeningVoters) return;
    if (optionIndex < 0 || optionIndex >= widget.poll.options.length) return;

    _isOpeningVoters = true;

    final option = widget.poll.options[optionIndex];

    // ✅ Open immediately with already available voters.
    final initialOptionVoters = _votePeople
        .where((voter) => voter.optionId == option.id)
        .toList();

    try {
      final routeFuture = Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VoteOptionVotersView(
            optionTitle: option.title,
            voters: initialOptionVoters,
            pollId: widget.poll.id,
            optionId: option.id,
            liveVoteStream: _voteRefreshController.stream,
            fetchVoters: _getVotePeopleForView,
          ),
        ),
      );

      // ✅ Fetch fresh voters after screen opens.
      unawaited(() async {
        final voters = await _getVotePeople();

        if (!mounted) return;

        setState(() {
          _votePeople = voters;

          if (voters.isNotEmpty) {
            final Map<int, int> countMap = <int, int>{};

            for (final voter in voters) {
              countMap[voter.optionId] = (countMap[voter.optionId] ?? 0) + 1;
            }

            for (final opt in widget.poll.options) {
              _localVoteCounts[opt.id] =
                  countMap[opt.id] ?? (_localVoteCounts[opt.id] ?? opt.voteCount);
            }
          }
        });

        _syncCurrentPoll();

        // ✅ Tell VoteOptionVotersView to refresh itself.
        _voteRefreshController.add(widget.poll.id);
      }());

      await routeFuture;
    } finally {
      _isOpeningVoters = false;
    }
  }

  Future<String?> _getToken() async {
    return await _secureStorageService.getAccessToken();
  }


  PollType _currentPollType() {
    if (widget.poll.pollType == 'multiple_images') return PollType.image;
    if (widget.poll.pollType == 'single_image') return PollType.imageText;
    return PollType.text;
  }

  PollFeedItem _currentPollFeedItem() {
    return PollFeedItem(
      id: widget.poll.id,
      allowComment: widget.poll.allowComment,
      pollType: _currentPollType(),
      isPollOfDay: false,
      userName: widget.userName,
      timeAgo: '',
      question: _cleanQuestion().isNotEmpty ? _cleanQuestion() : widget.poll.title,
      hashtag: _extractHashtag(),
      headerImageUrl: widget.poll.imageFullUrl,
      profileImageUrl: widget.profileImageUrl,
      options: widget.poll.options
          .map(
            (e) => PollOption(
          id: e.id,
          title: e.title,
          imageUrl: e.image,
          votes: _localVoteCounts[e.id] ?? e.voteCount,
          isChosen: _selectedOptionId == e.id,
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
      userId: widget.poll.userId,
      userHandle: widget.userHandle,
      isAnonymous: false,
      isMyPoll: false,
    );
  }

  void _syncCurrentPoll() {
    try {
      pollSyncController.updatePoll(_currentPollFeedItem());
    } catch (_) {}
  }

  Future<bool> _bookmarkApi() async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return false;

      final uri = Uri.parse('${ApiConstants.baseUrl}/polls/${widget.poll.id}/bookmark/');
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

  Future<bool> _voteApi({
    required int optionId,
    required bool isAnonymous,
  }) async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return false;

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/${widget.poll.id}/vote/',
      );
      print(widget.poll.id);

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
        print(optionId);
        print(isAnonymous);

        final response = await request.close();
        final responseBody = await response.transform(utf8.decoder).join();
        print(response.statusCode);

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

  Future<List<VoterItem>> _getVotePeople() async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return [];

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/${widget.poll.id}/vote-people/?page_size=1000',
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

  Future<List<TaggedPersonItem>> _getTaggedPeople() async {
    try {
      final token = await _getToken();
      if (token == null || token.isEmpty) return [];

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/${widget.poll.id}/tag-people/',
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
            profileImageUrl: _normalizeImageUrl(
              person['full_image'] ??
                  person['profile_image'] ??
                  person['image'],
            ),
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
    if (_isLoadingTaggedPeople) return;

    _isLoadingTaggedPeople = true;

    try {
      final people = await _getTaggedPeople();

      if (!mounted) return;

      setState(() {
        _taggedPeople = people;
      });

      _syncCurrentPoll();
    } finally {
      _isLoadingTaggedPeople = false;
    }
  }

  Future<bool> _reactApi() async {
    final token = await _getToken();
    if (token == null) return false;

    final uri = Uri.parse('${ApiConstants.baseUrl}/polls/${widget.poll.id}/react/');

    final client = HttpClient();
    try {
      final request = await client.postUrl(uri);

      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

      final response = await request.close();
      return response.statusCode == 200;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _vote(int optionIndex) async {
    if (_isVoted) return;
    if (_isVoting) return;
    if (optionIndex < 0 || optionIndex >= widget.poll.options.length) return;

    final selectedOption = widget.poll.options[optionIndex];

    setState(() {
      _isVoting = true;
    });

    final success = await _voteApi(
      optionId: selectedOption.id,
      isAnonymous: _voteAnonymously,
    );

    if (!mounted) return;

    if (!success) {
      setState(() {
        _isVoting = false;
      });
      return;
    }

    setState(() {
      // ✅ This is the key for showing voted/result state immediately
      _isVoted = true;
      _selectedOptionId = selectedOption.id;

      // ✅ Optimistic count
      _localVoteCounts[selectedOption.id] =
          (_localVoteCounts[selectedOption.id] ?? selectedOption.voteCount) + 1;

      _isVoting = false;
    });

    final voters = await _getVotePeople();

    if (!mounted) return;

    setState(() {
      _votePeople = voters;

      if (voters.isNotEmpty) {
        final Map<int, int> countMap = <int, int>{};

        for (final voter in voters) {
          countMap[voter.optionId] = (countMap[voter.optionId] ?? 0) + 1;
        }

        for (final option in widget.poll.options) {
          _localVoteCounts[option.id] =
              countMap[option.id] ?? (_localVoteCounts[option.id] ?? option.voteCount);
        }
      }

      // ✅ Keep this after voters sync too
      _isVoted = true;
      _selectedOptionId = selectedOption.id;
    });

    _syncCurrentPoll();
    _voteRefreshController.add(widget.poll.id);
  }

  void _toggleReaction() async {
    if (_isReacting) return;

    setState(() {
      _isReacting = true;
    });

    // Count before the request: the polls WebSocket can push the new
    // server count while the request is in flight, so don't add on top of it.
    final likesBeforeReact = _likes;
    final success = await _reactApi();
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
  void _openComments() {
    showCommentsBottomSheet(
      context,
      pollId: widget.poll.id,
      allowComment: widget.poll.allowComment,
      profileImageUrl: widget.profileImageUrl,
      liveCommentStream: _commentRefreshController.stream,
      onCommentCountChanged: (count) {
        if (!mounted) return;
        setState(() {
          _comments = count;
        });
        _syncCurrentPoll();
        _commentRefreshController.add(widget.poll.id);
      },
    );
  }

  int _getVoteCount(OtherUserPollOptionEntity option) {
    return _localVoteCounts[option.id] ?? option.voteCount;
  }

  int get _totalVotes {
    final total = widget.poll.options.fold<int>(
      0,
          (sum, option) => sum + (_localVoteCounts[option.id] ?? option.voteCount),
    );

    return total > 0 ? total : widget.poll.voteCount;
  }

  String _extractHashtag() {
    final regexMatches = RegExp(r'#[\w_]+')
        .allMatches(widget.poll.title)
        .map((e) => e.group(0)!)
        .toList();

    if (regexMatches.isNotEmpty) {
      return regexMatches.join(' ');
    }

    if (widget.poll.tags.isNotEmpty) {
      return widget.poll.tags
          .map((tag) => '#${tag.title.replaceAll(' ', '')}')
          .join(' ');
    }

    return '';
  }

  String _cleanQuestion() {
    return widget.poll.title
        .replaceAll(RegExp(r'#[\w_]+'), '')
        .replaceAll('\n', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  bool get _isSingleImagePoll => widget.poll.pollType == 'single_image';

  bool get _isMultipleImagePoll {
    if (widget.poll.pollType == 'multiple_images') {
      return true;
    }

    return widget.poll.options.any((option) => option.image.isNotEmpty);
  }

  Widget _buildPollBody(BuildContext context) {
    if (widget.poll.pollType == 'multiple_images') {
      return _buildImagePoll(context);
    }

    if (widget.poll.pollType == 'single_image') {
      return Column(
        children: [
          if (widget.poll.imageFullUrl.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(10.r),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Image.network(
                  widget.poll.imageFullUrl,
                  fit: BoxFit.cover,
                ),
              ),
            ),
          SizedBox(height: 12.h),
          _buildTextPoll(context),
        ],
      );
    }

    return _buildTextPoll(context);
  }

  Widget _buildTextPoll(BuildContext context) {
    final totalVotes = _totalVotes;

    if (widget.poll.options.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: List.generate(widget.poll.options.length, (index) {
        final option = widget.poll.options[index];
        final voteCount = _localVoteCounts[option.id] ?? option.voteCount;
        final percent = totalVotes == 0 ? 0.0 : voteCount / totalVotes;
        final isSelected = _selectedOptionId == option.id;

        if (!_isVoted) {
          return Padding(
            padding: EdgeInsets.only(
              bottom: index == widget.poll.options.length - 1 ? 0 : 10.h,
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(8.r),
              onTap: () => _vote(index),
              child: Container(
                height: 52.h,
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 14.w),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8.r),
                  border: Border.all(
                    color: context.colorScheme.outline.withAlpha(120),
                    width: 1,
                  ),
                  color: Colors.transparent,
                ),
                alignment: Alignment.centerLeft,
                child: Text(
                  option.title,
                  style: context.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w400,
                    height: 1.3,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          );
        }

        return Padding(
          padding: EdgeInsets.only(
            bottom: index == widget.poll.options.length - 1 ? 0 : 10.h,
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(8.r),
            onTap: () => _openOptionVoters(context, index),
            child: Container(
              height: 52.h,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(
                  color: context.colorScheme.outline.withAlpha(110),
                ),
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
                            color: isSelected
                                ? null
                                : Colors.white.withOpacity(0.10),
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
                                option.title,
                                style: context.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w500,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              '$voteCount votes',
                              style: context.bodySmall,
                            ),
                            SizedBox(width: 10.w),
                            Text(
                              '${(percent * 100).round()}%',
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
      }),
    );
  }

  Widget _buildImagePoll(BuildContext context) {
    if (widget.poll.options.isEmpty) {
      return const SizedBox.shrink();
    }

    if (!_isVoted) {
      return SizedBox(
        height: widget.poll.options.length <= 2 ? 220.h : 360.h,
        child: GridView.builder(
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 4.w,
            mainAxisSpacing: 4.h,
            childAspectRatio: 0.98,
          ),
          itemCount: widget.poll.options.length,
          itemBuilder: (context, index) {
            final option = widget.poll.options[index];

            return GestureDetector(
              onTap: () => _vote(index),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6.r),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      option.image,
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
                      bottom: 10.h,
                      child: Text(
                        option.title,
                        style: context.bodySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    }

    final totalVotes = _totalVotes;

    final rankedOptions = widget.poll.options.map((option) {
      final voteCount = _localVoteCounts[option.id] ?? option.voteCount;
      final percent = totalVotes == 0 ? 0.0 : voteCount / totalVotes;

      return _OtherProfileRankedImageOption(
        option: option,
        percent: percent,
      );
    }).toList();

    int originalIndexOf(dynamic option) {
      return widget.poll.options.indexWhere((e) => e.id == option.id);
    }

    int flexFromPercent(double percent) {
      return ((percent * 100).round() + 20).clamp(20, 120);
    }

    Widget votedTile(_OtherProfileRankedImageOption data) {
      final option = data.option;
      final voteCount = _localVoteCounts[option.id] ?? option.voteCount;
      final percentText = '${(data.percent * 100).round()}%';
      final votesText = '($voteCount Votes)';
      final isSelected = _selectedOptionId == option.id;

      return GestureDetector(
        onTap: () => _openOptionVoters(context, originalIndexOf(option)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(6.r),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(
                option.image,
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
              if (isSelected)
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6.r),
                      border: Border.all(
                        color: gradientBlue,
                        width: 2,
                      ),
                    ),
                  ),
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
                        style: context.bodyLarge?.copyWith(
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
                  option.title,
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

    if (rankedOptions.length == 1) {
      return SizedBox(
        height: 260.h,
        child: votedTile(rankedOptions[0]),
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
              child: votedTile(first),
            ),
            SizedBox(width: 4.w),
            Expanded(
              flex: flexFromPercent(second.percent),
              child: votedTile(second),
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
      height: rankedOptions.length == 3 ? 320.h : 360.h,
      child: Row(
        children: [
          Expanded(
            flex: flexFromPercent(leftMax),
            child: Column(
              children: [
                Expanded(
                  flex: flexFromPercent(first.percent),
                  child: votedTile(first),
                ),
                SizedBox(height: 4.h),
                Expanded(
                  flex: flexFromPercent(third.percent),
                  child: votedTile(third),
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
                  child: votedTile(second),
                ),
                SizedBox(height: 4.h),
                Expanded(
                  flex: flexFromPercent(fourth.percent),
                  child: votedTile(fourth),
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
    final hashtag = _extractHashtag();
    final question = _cleanQuestion().isNotEmpty ? _cleanQuestion() : poll.title;
    final taggedTitle = _buildTaggedTitle(context, widget.userName);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(height: 16.h),

        _ProfilePollHeader(
          userName: widget.userName,
          userHandle: widget.userHandle,
          profileImageUrl: widget.profileImageUrl,
          createdAt: poll.createdAt,
          taggedTitle: taggedTitle,
          isUserFollowing: widget.isUserFollowing,
          onToggleUserFollow: widget.onToggleUserFollow,
          onMoreTap: () => showPollOptionsBottomSheet(
            context,
            item: PollFeedItem(
              id: poll.id,
              allowComment: poll.allowComment,
              pollType: poll.pollType == 'multiple_images'
                  ? PollType.image
                  : poll.pollType == 'single_image'
                  ? PollType.imageText
                  : PollType.text,
              isPollOfDay: false,
              userName: widget.userName,
              timeAgo: '',
              question: _cleanQuestion().isNotEmpty ? _cleanQuestion() : poll.title,
              hashtag: _extractHashtag(),
              headerImageUrl: poll.imageFullUrl,
              profileImageUrl: widget.profileImageUrl,
              options: poll.options
                  .map(
                    (e) => PollOption(
                  id: e.id,
                  title: e.title,
                  imageUrl: e.image,
                  votes: _localVoteCounts[e.id] ?? e.voteCount,
                  isChosen: _selectedOptionId == e.id,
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
              userId: widget.poll.userId,
              userHandle: widget.userHandle,
              isAnonymous: false,
              isMyPoll: false,
            ),
            onAnonymousVoteChanged: (value) {
              setState(() {
                _voteAnonymously = value;
              });
            },
            onBookmarkTap: () async {
              if (_isBookmarking) return;

              setState(() {
                _isBookmarking = true;
              });

              final success = await _bookmarkApi();
              if (!mounted) return;

              setState(() {
                _isBookmarking = false;
              });

              if (!success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Failed to update bookmark')),
                );
                return;
              }

              setState(() {
                _isBookmarked = !_isBookmarked;
              });

              _syncCurrentPoll();

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    _isBookmarked ? 'Bookmark added' : 'Bookmark removed',
                  ),
                ),
              );
            },
            onReportTap: (reason) async {
              final success = await PollActionsApi.reportPoll(pollId: widget.poll.id, reason: reason);
              if (!mounted) return;

              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Poll reported successfully')),
                );
              }
            },
            onShareTap: () {
              PollShareTracker.record(poll.id);
              final link = 'https://pollableapp.com/poll/${poll.id}';
              Share.share(link);
            },
          ),
        ),

        SizedBox(height: 16.h),

        Text(
          question,
          style: context.bodyMedium,
        ),

        if (hashtag.isNotEmpty) ...[
          SizedBox(height: 8.h),
          Text(
            hashtag,
            style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
              color: appTextBlue,
              fontWeight: FontWeight.w400,
              height: 1.5.h,
            ),
          ),
        ],

        SizedBox(height: 8.h),

        if (_isSingleImagePoll) ...[
          _ProfileHeaderImage(url: poll.imageFullUrl),
          SizedBox(height: 12.h),
          _InteractiveTextPollResults(
            options: poll.options,
            totalVotes: _totalVotes,
            localVoteCounts: _localVoteCounts,
            isVoted: _isVoted,
            selectedOptionId: _selectedOptionId,
            onOptionTap: (index) {
              if (_isVoted) {
                _openOptionVoters(context, index);
              } else {
                _vote(index);
              }
            },
          ),
        ] else if (_isMultipleImagePoll) ...[
          _InteractiveImagePollGrid(
            options: poll.options,
            totalVotes: _totalVotes,
            localVoteCounts: _localVoteCounts,
            isVoted: _isVoted,
            selectedOptionId: _selectedOptionId,
            onOptionTap: (index) {
              if (_isVoted) {
                _openOptionVoters(context, index);
              } else {
                _vote(index);
              }
            },
          ),
        ] else ...[
          _InteractiveTextPollResults(
            options: poll.options,
            totalVotes: _totalVotes,
            localVoteCounts: _localVoteCounts,
            isVoted: _isVoted,
            selectedOptionId: _selectedOptionId,
            onOptionTap: (index) {
              if (_isVoted) {
                _openOptionVoters(context, index);
              } else {
                _vote(index);
              }
            },
          ),
        ],

        SizedBox(height: 12.h),

        _InteractiveProfileActionsRow(
          likes: _likes,
          comments: _comments,
          isReacted: _isReacted,
          onReactTap: _toggleReaction,
          onReactCountTap: _openReactorsBottomSheet,
          onCommentTap: _openComments,
          onPollTap: () => showPollDemographicsBottomSheet(
            context,
            pollId: poll.id,
          ),
          onShareTap: () {
            PollShareTracker.record(poll.id);
            final link = 'https://pollableapp.com/poll/${poll.id}';
            Share.share(link);
          },
        ),

        SizedBox(height: 32.h),
      ],
    );
  }
}

class _ProfileHeaderImage extends StatelessWidget {
  final String? url;

  const _ProfileHeaderImage({
    required this.url,
  });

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
          errorBuilder: (_, __, ___) => Container(
            color: context.colorScheme.surfaceContainerHighest,
            alignment: Alignment.center,
            child: Icon(
              Icons.broken_image_outlined,
              size: 28.r,
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfilePollImageTile extends StatelessWidget {
  final String imageUrl;
  final String title;
  final String? percentage;
  final bool showOverlay;
  final bool isChosen;

  const _ProfilePollImageTile({
    required this.imageUrl,
    required this.title,
    this.percentage,
    this.isChosen = false,
    required this.showOverlay,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6.r),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            imageUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              color: context.colorScheme.surfaceContainerHighest,
              alignment: Alignment.center,
              child: Icon(
                Icons.broken_image_outlined,
                size: 28.r,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.black.withOpacity(0),
                  Colors.black.withOpacity(0),
                  Colors.black.withOpacity(0.8),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          if (showOverlay && percentage != null)
            Center(
              child: Container(
                padding: EdgeInsets.symmetric(
                  horizontal: 18.w,
                  vertical: 18.h,
                ),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isChosen
                      ? gradientPurple.withOpacity(0.20)
                      : appDarkCardBG.withOpacity(0.5),
                ),
                alignment: Alignment.center,
                child: Text(
                  percentage!,
                  textAlign: TextAlign.center,
                  style: ContextExtension(context).textTheme.titleMedium?.copyWith(
                    color: appDarkTextPrimary,
                    fontWeight: FontWeight.w700,
                    height: 1.5,
                  ),
                ),
              ),
            ),
          Positioned(
            left: 10.w,
            right: 10.w,
            bottom: 10.h,
            child: Text(
              title,
              style: ContextExtension(context).textTheme.displaySmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w400,
                height: 1.4286.h,
                fontSize: 14.sp,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfilePollHeader extends StatelessWidget {
  final String userName;
  final String userHandle;
  final String profileImageUrl;
  final String createdAt;
  final InlineSpan taggedTitle;
  final VoidCallback onMoreTap;
  final bool isUserFollowing;
  final VoidCallback onToggleUserFollow;

  const _ProfilePollHeader({
    required this.userName,
    required this.userHandle,
    required this.profileImageUrl,
    required this.createdAt,
    required this.taggedTitle,
    required this.onMoreTap,
    required this.isUserFollowing,
    required this.onToggleUserFollow,
  });

  String _timeAgo(String dateTimeString) {
    final dateTime = DateTime.tryParse(dateTimeString);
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
    final isDark = context.themeData.brightness == Brightness.dark;
    final onSurface = context.colorScheme.onSurface;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 20.r,
          backgroundImage:
          profileImageUrl.isNotEmpty ? NetworkImage(profileImageUrl) : AssetImage(Assets.images.dummyProfileImageLogo),
          /*child: profileImageUrl.isEmpty
              ? Text(
            userName.isNotEmpty ? userName[0].toUpperCase() : '?',
          )
              : null,*/
        ),
        SizedBox(width: 8.w),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: taggedTitle,
                softWrap: true,
              ),
              Text(
                isDark ? userHandle : _timeAgo(createdAt),
                style: ContextExtension(context).textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w400,
                  height: 1.3.h,
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            GestureDetector(
              onTap: onToggleUserFollow,
              child: Icon(
                isUserFollowing
                    ? Icons.person_remove_alt_1_outlined
                    : Icons.person_add_alt_1_outlined,
                size: 22.r,
                color: onSurface.withOpacity(0.9),
              ),
            ),
            SizedBox(width: 12.w),
            GestureDetector(
              onTap: onMoreTap,
              child: Icon(
                Icons.more_vert,
                size: 20.r,
                color: onSurface.withOpacity(0.9),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _InteractiveImagePollGrid extends StatelessWidget {
  final List<OtherUserPollOptionEntity> options;
  final int totalVotes;
  final Map<int, int> localVoteCounts;
  final bool isVoted;
  final int? selectedOptionId;
  final ValueChanged<int> onOptionTap;

  const _InteractiveImagePollGrid({
    required this.options,
    required this.totalVotes,
    required this.localVoteCounts,
    required this.isVoted,
    required this.selectedOptionId,
    required this.onOptionTap,
  });

  int _flexFromPercent(double percent) {
    return ((percent * 100).round() + 20).clamp(20, 120);
  }

  Widget _normalTile(
      BuildContext context,
      OtherUserPollOptionEntity option,
      int index,
      ) {
    return GestureDetector(
      onTap: () => onOptionTap(index),
      child: _ProfilePollImageTile(
        imageUrl: option.image,
        title: option.title,
        showOverlay: false,
      ),
    );
  }

  Widget _votedTile(
      BuildContext context,
      OtherUserPollOptionEntity option,
      double percent,
      ) {
    final index = options.indexWhere((e) => e.id == option.id);
    final voteCount = localVoteCounts[option.id] ?? option.voteCount;

    return GestureDetector(
      onTap: () => onOptionTap(index),
      child: _ProfilePollImageTile(
        imageUrl: option.image,
        title: option.title,
        percentage: '${(percent * 100).round()}%\n($voteCount Votes)',
        showOverlay: true,
        isChosen: selectedOptionId == option.id,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (options.isEmpty) return const SizedBox.shrink();

    if (!isVoted) {
      return SizedBox(
        height: options.length <= 2 ? 220.h : 360.h,
        child: GridView.builder(
          itemCount: options.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 4.w,
            mainAxisSpacing: 4.h,
            childAspectRatio: 0.98,
          ),
          itemBuilder: (context, index) {
            return _normalTile(context, options[index], index);
          },
        ),
      );
    }

    final ranked = options.map((option) {
      final voteCount = localVoteCounts[option.id] ?? option.voteCount;
      final percent = totalVotes == 0 ? 0.0 : voteCount / totalVotes;
      return MapEntry(option, percent);
    }).toList();

    if (ranked.length == 1) {
      return SizedBox(
        height: 260.h,
        child: _votedTile(context, ranked[0].key, ranked[0].value),
      );
    }

    if (ranked.length == 2) {
      final first = ranked[0];
      final second = ranked[1];

      return SizedBox(
        height: 260.h,
        child: Row(
          children: [
            Expanded(
              flex: _flexFromPercent(first.value),
              child: _votedTile(context, first.key, first.value),
            ),
            SizedBox(width: 4.w),
            Expanded(
              flex: _flexFromPercent(second.value),
              child: _votedTile(context, second.key, second.value),
            ),
          ],
        ),
      );
    }

    final first = ranked[0];
    final second = ranked.length > 1 ? ranked[1] : ranked[0];
    final third = ranked.length > 2 ? ranked[2] : ranked[0];
    final fourth = ranked.length > 3 ? ranked[3] : ranked[1];

    final leftMax = first.value > third.value ? first.value : third.value;
    final rightMax = second.value > fourth.value ? second.value : fourth.value;

    return SizedBox(
      height: ranked.length == 3 ? 320.h : 360.h,
      child: Row(
        children: [
          Expanded(
            flex: _flexFromPercent(leftMax),
            child: Column(
              children: [
                Expanded(
                  flex: _flexFromPercent(first.value),
                  child: _votedTile(context, first.key, first.value),
                ),
                SizedBox(height: 4.h),
                Expanded(
                  flex: _flexFromPercent(third.value),
                  child: _votedTile(context, third.key, third.value),
                ),
              ],
            ),
          ),
          SizedBox(width: 4.w),
          Expanded(
            flex: _flexFromPercent(rightMax),
            child: Column(
              children: [
                Expanded(
                  flex: _flexFromPercent(second.value),
                  child: _votedTile(context, second.key, second.value),
                ),
                SizedBox(height: 4.h),
                Expanded(
                  flex: _flexFromPercent(fourth.value),
                  child: _votedTile(context, fourth.key, fourth.value),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OtherProfileRankedImageOption {
  final dynamic option;
  final double percent;

  _OtherProfileRankedImageOption({
    required this.option,
    required this.percent,
  });
}

class _InteractiveTextPollResults extends StatelessWidget {
  final List<OtherUserPollOptionEntity> options;
  final int totalVotes;
  final Map<int, int> localVoteCounts;
  final bool isVoted;
  final int? selectedOptionId;
  final ValueChanged<int> onOptionTap;

  const _InteractiveTextPollResults({
    required this.options,
    required this.totalVotes,
    required this.localVoteCounts,
    required this.isVoted,
    required this.selectedOptionId,
    required this.onOptionTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: List.generate(options.length, (index) {
        final option = options[index];
        final voteCount = localVoteCounts[option.id] ?? option.voteCount;
        final percent = totalVotes == 0 ? 0.0 : (voteCount / totalVotes).toDouble();
        final percentText = '${(percent * 100).round()}%';
        final isSelected = selectedOptionId == option.id;

        return Padding(
          padding: EdgeInsets.only(bottom: 10.h),
          child: GestureDetector(
            onTap: () => onOptionTap(index),
            child: Container(
              height: 48.h,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8.r),
                border: Border.all(color: context.colorScheme.outline),
                color: Colors.transparent,
              ),
              child: isVoted
                  ? ClipRRect(
                borderRadius: BorderRadius.circular(8.r),
                child: Stack(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: percent,
                        child: Container(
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
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w),
                      child: Center(
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                option.title,
                                style: ContextExtension(context)
                                    .textTheme
                                    .bodyMedium
                                    ?.copyWith(
                                  fontWeight: FontWeight.w400,
                                  height: 1.3,
                                ),
                              ),
                            ),
                            Text(
                              '$voteCount votes',
                              style: ContextExtension(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w400),
                            ),
                            SizedBox(width: 12.w),
                            Text(
                              percentText,
                              style: ContextExtension(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              )
                  : Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    option.title,
                    style: ContextExtension(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(
                      fontWeight: FontWeight.w400,
                      height: 1.3,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _ProfileImagePollGrid extends StatelessWidget {
  final List<OtherUserPollOptionEntity> options;

  const _ProfileImagePollGrid({
    required this.options,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.themeData.brightness == Brightness.dark;

    final int maxVoteCount = options.isEmpty
        ? 0
        : options.map((e) => e.voteCount).reduce((a, b) => a > b ? a : b);

    return GridView.builder(
      itemCount: options.length,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 4.w,
        mainAxisSpacing: 4.h,
        childAspectRatio: 0.98,
      ),
      itemBuilder: (context, index) {
        final option = options[index];

        return _ProfilePollImageTile(
          imageUrl: option.image,
          title: option.title,
          percentage: isDark
              ? '${option.percentage.round()}%\n(${option.voteCount} Votes)'
              : null,
          showOverlay: isDark,
          isChosen: option.voteCount == maxVoteCount && maxVoteCount > 0,
        );
      },
    );
  }
}

class _ProfileTextPollResults extends StatelessWidget {
  final List<OtherUserPollOptionEntity> options;
  final int totalVotes;

  const _ProfileTextPollResults({
    required this.options,
    required this.totalVotes,
  });

  @override
  Widget build(BuildContext context) {
    final items = options
        .map(
          (e) => _TextPollResultData(
        title: e.title,
        votes: '${e.voteCount} votes',
        percent: '${e.percentage.round()}%',
        widthFactor: totalVotes == 0
            ? 0
            : (e.voteCount / totalVotes).clamp(0.0, 1.0).toDouble(),
      ),
    )
        .toList();

    return Column(
      children: items
          .map(
            (e) => Padding(
          padding: EdgeInsets.only(bottom: 10.h),
          child: _ProfileResultProgressTile(data: e),
        ),
      )
          .toList(),
    );
  }
}

class _TextPollResultData {
  final String title;
  final String votes;
  final String percent;
  final double widthFactor;

  const _TextPollResultData({
    required this.title,
    required this.votes,
    required this.percent,
    required this.widthFactor,
  });
}

class _ProfileResultProgressTile extends StatelessWidget {
  final _TextPollResultData data;

  const _ProfileResultProgressTile({
    required this.data,
  });

  @override
  Widget build(BuildContext context) {
    final border = context.colorScheme.outline;
    final fillColor = context.colorScheme.secondaryContainer;

    return Container(
      height: 48.h,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8.r),
        border: Border.all(color: border),
        color: Colors.transparent,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(8.r),
        child: Stack(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: data.widthFactor,
                child: Container(
                  color: fillColor,
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Center(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        data.title,
                        style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w400,
                          height: 1.3,
                        ),
                      ),
                    ),
                    Text(
                      data.votes,
                      style: ContextExtension(context).textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Text(
                      data.percent,
                      style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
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
    );
  }
}

class _InteractiveProfileActionsRow extends StatelessWidget {
  final int likes;
  final int comments;
  final bool isReacted;
  final VoidCallback onReactTap;
  final VoidCallback onReactCountTap;
  final VoidCallback onCommentTap;
  final VoidCallback onPollTap;
  final VoidCallback onShareTap;

  const _InteractiveProfileActionsRow({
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
        Row(
          children: [
            GestureDetector(
              onTap: onReactTap,
              child: Icon(
                isReacted ? Icons.favorite : Icons.favorite_border,
                color: isReacted ? Colors.red : iconColor,
                size: 22.r,
              ),
            ),
            SizedBox(width: 8.w),
            GestureDetector(
              onTap: onReactCountTap,
              child: Text(
                "$likes",
                style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w400,
                ),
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
            GestureDetector(
              onTap: onCommentTap,
              child: Text(
                "$comments",
                style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w400,
                ),
              ),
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

class _ProfileActionsRow extends StatelessWidget {
  final int likes;
  final int comments;

  const _ProfileActionsRow({
    required this.likes,
    required this.comments,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = context.colorScheme.onSurface.withAlpha(180);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _ProfileSvgActionIcon(
          svgPath: 'images/ic_heart.svg',
          label: "$likes",
          color: iconColor,
          onTap: () {},
        ),
        _ProfileSvgActionIcon(
          svgPath: 'images/ic_poll.svg',
          label: "",
          color: iconColor,
          onTap: () => showUnlockDemographicsDialog(context),
        ),
        GestureDetector(
          onTap: () {},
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

class _ProfileSvgActionIcon extends StatelessWidget {
  final String svgPath;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ProfileSvgActionIcon({
    required this.svgPath,
    required this.label,
    required this.color,
    required this.onTap,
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
          Text(
            label,
            style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ],
    );
  }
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
