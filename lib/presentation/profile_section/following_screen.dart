import 'package:davebarzz/presentation/common_widgets/user_social_action_helper.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/presentation/home/other_profile_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../domain/entities/social/following_entity.dart';
import '../../domain/usecases/social/follow_user_usecase.dart';
import '../../domain/usecases/social/unfollow_user_usecase.dart';
import '../../gen/assets.gen.dart';
import '../common_widgets/binding/social_follow_binding.dart';
import '../home/binding/other_profile_binding.dart';
import '../message_screen/bindings/message_binding.dart';
import '../message_screen/controller/message_controller.dart';
import 'controller/following_controller.dart';
import 'package:davebarzz/presentation/profile_section/controller/profile_controller.dart';
import '../common_widgets/inner_nav_frame.dart';

class FollowingScreen extends StatefulWidget {
  final int? userId;

  const FollowingScreen({
    super.key,
    this.userId,
  });

  @override
  State<FollowingScreen> createState() => _FollowingScreenState();
}

class _FollowingScreenState extends State<FollowingScreen> {
  late final FollowingController controller;
  late final FollowUserUseCase followUserUseCase;
  late final UnfollowUserUseCase unfollowUserUseCase;

  Future<void> _toggleFollow(FollowingEntity item) async {
    final index = controller.following.indexWhere((e) => e.id == item.id);
    if (index == -1) return;

    final current = controller.following[index];
    final willUnfollow = current.isFollowedByMe;

    try {
      if (willUnfollow) {
        await unfollowUserUseCase(userId: current.id);
        controller.following[index] = FollowingEntity(
          id: current.id,
          username: current.username,
          name: current.name,
          phone: current.phone,
          image: current.image,
          followedAt: current.followedAt,
          isFollowedByMe: false,
        );
      } else {
        await followUserUseCase(userId: current.id);
        controller.following[index] = FollowingEntity(
          id: current.id,
          username: current.username,
          name: current.name,
          phone: current.phone,
          image: current.image,
          followedAt: current.followedAt,
          isFollowedByMe: true,
        );
      }
      controller.following.refresh();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              willUnfollow
                  ? 'Failed to unfollow user'
                  : 'Failed to follow user',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _toggleBlockUser({
    required int userId,
  }) async {
    if (userId == 0) return;

    MessageBinding().dependencies();

    final messageController = Get.find<MessageController>();

    final wasBlocked = messageController.blockedUserIds.contains(userId);
    final success = await messageController.toggleBlockForUser(userId);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? wasBlocked
              ? 'User unblocked successfully'
              : 'User blocked successfully'
              : wasBlocked
              ? 'Failed to unblock user'
              : 'Failed to block user',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  bool _isBlocked(int userId) =>
      Get.isRegistered<MessageController>() &&
      Get.find<MessageController>().blockedUserIds.contains(userId);

  @override
  void initState() {
    super.initState();
    controller = Get.find<FollowingController>();

    SocialFollowBinding().dependencies();
    followUserUseCase = Get.find<FollowUserUseCase>();
    unfollowUserUseCase = Get.find<UnfollowUserUseCase>();

    // Needed for the Block/Unblock label in each row's menu.
    MessageBinding().dependencies();
    Get.find<MessageController>().loadBlockedUsers();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.fetchFollowing(userId: widget.userId);
    });
  }

  // My own list: the server total (the list itself is paginated).
  int _totalCount() {
    final loaded = controller.following.length;
    if (widget.userId != null || !Get.isRegistered<ProfileController>()) return loaded;
    final total = Get.find<ProfileController>().profile.value?.followingCount;
    return total == null || total < loaded ? loaded : total;
  }

  @override
  Widget build(BuildContext context) {
    return InnerNavFrame(
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: () => context.screenPop(),
            icon: const Icon(Icons.arrow_back_ios_new),
          ),
          title: Text(
            "Following",
            style: ContextExtension(context).textTheme.headlineMedium,
          ),
          centerTitle: true,
          backgroundColor: context.colorScheme.surface,
          scrolledUnderElevation: 0,
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Divider(color: context.colorScheme.outline),
            verticalSpace(20),
            Container(
              margin: EdgeInsets.symmetric(horizontal: 14.w),
              child: Theme(
                data: Theme.of(context).copyWith(
                  inputDecorationTheme: InputDecorationTheme(
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: context.colorScheme.outline),
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    border: OutlineInputBorder(
                      borderSide: BorderSide(color: context.colorScheme.outline),
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    disabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: context.colorScheme.outline),
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                  ),
                ),
                child: TextField(
                  cursorColor: context.colorScheme.onSurface,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: "Search",
                    contentPadding: EdgeInsets.all(12),
                  ),
                ),
              ),
            ),
            verticalSpace(20),
            Obx(
                  () => Container(
                margin: EdgeInsets.symmetric(horizontal: 14.w),
                child: Text(
                  "${_totalCount()} Following",
                  style: ContextExtension(context).textTheme.headlineMedium,
                ),
              ),
            ),
            verticalSpace(16),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (controller.following.isEmpty) {
                  return Center(
                    child: Text(
                      "No following found",
                      style: ContextExtension(context).textTheme.bodyMedium,
                    ),
                  );
                }

                return NotificationListener<ScrollNotification>(
                  // Near the bottom: fetch the next page.
                  onNotification: (n) {
                    if (n.metrics.extentAfter < 300) controller.loadMore();
                    return false;
                  },
                  child: RefreshIndicator(
                  onRefresh: () => controller.fetchFollowing(userId: widget.userId),
                  child: ListView.builder(
                    itemCount: controller.following.length,
                    itemBuilder: (ctx, index) {
                      final item = controller.following[index];

                      return ListTile(
                        onTap: () {
                          OtherProfileBinding().dependencies();
                          context.screenPush(
                            OtherProfileView(
                              userId: item.id,
                              userName: item.name,
                              userHandle: '@${item.username}',
                              profileImageUrl: item.image ?? '',
                            ),
                          );
                        },
                        leading: CircleAvatar(
                          radius: 24.r,
                          backgroundImage: (item.image != null && item.image!.isNotEmpty)
                              ? NetworkImage(item.image!)
                              : AssetImage(Assets.images.dummyProfileImageLogo),
                          /*child: (item.image == null || item.image!.isEmpty)
                              ? const Icon(Icons.person)
                              : null,*/
                        ),
                        title: Text(
                          item.name,
                          style: ContextExtension(context).textTheme.headlineMedium?.copyWith(
                            fontSize: 18,
                          ),
                        ),
                        subtitle: Text(
                          '@${item.username}',
                          style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 14,
                          ),
                        ),
                        // No menu on my own row (e.g. in someone else's list).
                        trailing: isCurrentUser(item.id) ? null : PopupMenuButton<int>(
                          icon: const Icon(Icons.more_vert_outlined),
                          color: context.colorScheme.secondaryContainer,
                          offset: const Offset(25, 40),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          onSelected: (result) async {
                            if (result == 0) {
                              await _toggleFollow(item);
                            }
                            else if (result == 99) {
                              await _toggleBlockUser(userId: item.id);
                            }
                          },
                          itemBuilder: (BuildContext context) => [
                            PopupMenuItem(
                              value: 0,
                              child: Text(
                                item.isFollowedByMe ? 'Unfollow' : 'Follow',
                                style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                                  color: context.colorScheme.onSurface.withAlpha(200),
                                ),
                              ),
                            ),
                            PopupMenuItem(
                              value: 99,
                              child: Text(
                                _isBlocked(item.id) ? 'Unblock' : 'Block',
                                style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                                  color: context.colorScheme.onSurface.withAlpha(200),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}