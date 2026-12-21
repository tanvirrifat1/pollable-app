import 'dart:convert';

import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/presentation/message_screen/chat_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../config/colors.dart';
import '../../domain/entities/chat_message_entity.dart';
import '../../data/models/poll/message_request_model.dart';
import '../../domain/usecases/other_profile/get_other_user_profile_usecase.dart';
import '../../domain/usecases/social/follow_user_usecase.dart';
import '../../domain/usecases/social/unfollow_user_usecase.dart';
import '../../gen/assets.gen.dart';
import '../common_widgets/binding/social_follow_binding.dart';
import '../home/binding/other_profile_binding.dart';
import '../home/other_profile_view.dart';
import 'controller/message_controller.dart';

class MessageRequestScreen extends StatefulWidget {
  final MessageRequestModel? request;

  const MessageRequestScreen({
    super.key,
    this.request,
  });

  @override
  State<MessageRequestScreen> createState() => _MessageRequestScreenState();
}

class _MessageRequestScreenState extends State<MessageRequestScreen> {
  late final MessageController controller;
  late final GetOtherUserProfileUsecase getOtherUserProfileUsecase;
  late final FollowUserUseCase followUserUseCase;
  late final UnfollowUserUseCase unfollowUserUseCase;

  final RxBool isRequestFollowLoading = false.obs;
  final RxString requestFollowMenuText = 'Follow'.obs;
  final RxBool isRequestUserFollowing = false.obs;
  final RxBool requestUserFollowsMe = false.obs;

  String _formatTime(DateTime value) {
    final date = value.toLocal();
    int hour = date.hour % 12;
    if (hour == 0) hour = 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final suffix = date.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $suffix';
  }

  String _formatDate(DateTime value) {
    final date = value.toLocal();
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }

  void _openSenderProfile({
    required int userId,
    required String name,
    required String username,
    required String image,
  }) {
    if (userId == 0) return;

    OtherProfileBinding().dependencies();

    final handle = username.trim().isEmpty
        ? ''
        : username.trim().startsWith('@')
        ? username.trim()
        : '@${username.trim()}';

    context.screenPush(
      OtherProfileView(
        userId: userId,
        userName: name,
        userHandle: handle,
        profileImageUrl: image,
      ),
    );
  }

  Future<void> _loadRequestFollowState(int senderId) async {
    if (senderId == 0) return;

    try {
      final profile = await getOtherUserProfileUsecase(userId: senderId);

      isRequestUserFollowing.value = profile.isFollowing;
      requestUserFollowsMe.value = profile.followsMe;

      if (profile.isFollowing) {
        requestFollowMenuText.value = 'Unfollow';
      } else {
        requestFollowMenuText.value = 'Follow';
      }
    } catch (_) {
      requestFollowMenuText.value = 'Follow';
    }
  }

  Future<void> _toggleRequestFollow(int senderId) async {
    if (senderId == 0 || isRequestFollowLoading.value) return;

    final wasFollowing = isRequestUserFollowing.value;

    try {
      isRequestFollowLoading.value = true;

      if (wasFollowing) {
        await unfollowUserUseCase(userId: senderId);
      } else {
        await followUserUseCase(userId: senderId);
      }

      await _loadRequestFollowState(senderId);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasFollowing
                ? 'User unfollowed successfully'
                : 'User followed successfully',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            wasFollowing
                ? 'Failed to unfollow user'
                : 'Failed to follow user',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      isRequestFollowLoading.value = false;
    }
  }

  Widget buildChatImage(String imageValue, double width) {
    if (imageValue.startsWith('data:image')) {
      try {
        final base64Part = imageValue.split(',').last;
        final bytes = base64Decode(base64Part);
        return ClipRRect(
          borderRadius: BorderRadius.circular(12.r),
          child: Image.memory(
            bytes,
            width: width,
            fit: BoxFit.cover,
          ),
        );
      } catch (_) {}
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12.r),
      child: Image.network(
        imageValue,
        width: width,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return Container(
            width: width,
            height: 160.h,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: const Icon(Icons.broken_image_outlined),
          );
        },
      ),
    );
  }

  Widget _buildSeparator(String text) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      child: Center(
        child: Text(
          text,
          style: context.bodySmall?.copyWith(color: Colors.grey),
        ),
      ),
    );
  }

  bool _shouldShowTimeSeparator(
      ChatMessageEntity current,
      ChatMessageEntity? previous,
      ) {
    if (previous == null) return true;
    return current.createdAt.difference(previous.createdAt).inMinutes >= 20;
  }

  bool _shouldShowDateSeparator(
      ChatMessageEntity current,
      ChatMessageEntity? previous,
      ) {
    if (previous == null) return true;
    final a = current.createdAt.toLocal();
    final b = previous.createdAt.toLocal();
    return a.year != b.year || a.month != b.month || a.day != b.day;
  }

  Future<void> _blockAndGoBack(int senderId) async {
    controller.syncBlockedStateForUser(senderId);
    final blocked = await controller.blockCurrentChatUser();
    if (blocked && mounted) {
      context.screenPop();
    }
  }

  @override
  void initState() {
    super.initState();

    controller = Get.find<MessageController>();

    OtherProfileBinding().dependencies();
    SocialFollowBinding().dependencies();

    getOtherUserProfileUsecase = Get.find<GetOtherUserProfileUsecase>();
    followUserUseCase = Get.find<FollowUserUseCase>();
    unfollowUserUseCase = Get.find<UnfollowUserUseCase>();
  }

  @override
  Widget build(BuildContext context) {
    final request = widget.request ?? controller.selectedMessageRequest.value;
    final sender = request?.senderData;
    final requestId = request?.id ?? 0;
    final senderId = request?.sender ?? 0;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (senderId != 0) {
        _loadRequestFollowState(senderId);
      }
    });

    return Scaffold(
      appBar: AppBar(
        backgroundColor: context.colorScheme.surface,
        scrolledUnderElevation: 0,
        toolbarHeight: kToolbarHeight + 22.h,
        elevation: 0,
        leadingWidth: 95.w,
        centerTitle: false,
        leading: Padding(
          padding: EdgeInsets.only(left: 15.w),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => context.screenPop(),
                child: const Icon(Icons.arrow_back_ios),
              ),
              horizontalSpace(8),
              GestureDetector(
                onTap: () {
                  _openSenderProfile(
                    userId: senderId,
                    name: sender?.name ?? '',
                    username: sender?.username ?? '',
                    image: sender?.fullImage ?? '',
                  );
                },
                child: CircleAvatar(
                  radius: 20.r,
                  backgroundImage: sender?.fullImage != null
                      ? NetworkImage(sender!.fullImage!)
                      : AssetImage(Assets.images.dummyProfileImageLogo),
                  /*child: sender?.fullImage == null
                      ? Text(
                    sender?.name.isNotEmpty == true ? sender!.name[0] : '?',
                  )
                      : null,*/
                ),
              ),
            ],
          ),
        ),
        title: Obx(
              () => GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              _openSenderProfile(
                userId: senderId,
                name: sender?.name ?? '',
                username: sender?.username ?? '',
                image: sender?.fullImage ?? '',
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sender?.name ?? '',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  controller.otherUserStatus.value.isEmpty
                      ? 'Offline'
                      : controller.otherUserStatus.value,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
        actions: [
          PopupMenuButton<int>(
            icon: const Icon(Icons.more_vert_outlined),
            color: context.colorScheme.secondaryContainer,
            offset: const Offset(25, 40),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10.r),
            ),
            onSelected: (value) async {
              if (value == 0) {
                _openSenderProfile(
                  userId: senderId,
                  name: sender?.name ?? '',
                  username: sender?.username ?? '',
                  image: sender?.fullImage ?? '',
                );
              } else if (value == 1) {
                await _toggleRequestFollow(senderId);
              } else if (value == 2) {
                if (requestId == 0) return;

                final deleted =
                await controller.rejectAndDeleteMessageRequestById(requestId);

                if (!mounted) return;

                if (deleted) {
                  if (controller.messageRequests.isEmpty) {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  } else {
                    context.screenPop();
                  }
                }
              } else if (value == 3) {
                if (senderId == 0) return;
                await _blockAndGoBack(senderId);
              }
            },
            itemBuilder: (BuildContext context) => [
              PopupMenuItem(
                value: 0,
                child: Text(
                  'View Profile',
                  style: context.bodyMedium?.copyWith(
                    color: context.colorScheme.onSurface.withAlpha(200),
                  ),
                ),
              ),
              PopupMenuItem(
                value: 1,
                child: Obx(
                      () => Text(
                    isRequestFollowLoading.value
                        ? 'Please wait...'
                        : requestFollowMenuText.value,
                    style: context.bodyMedium?.copyWith(
                      color: context.colorScheme.onSurface.withAlpha(200),
                    ),
                  ),
                ),
              ),
              PopupMenuItem(
                value: 2,
                child: Text(
                  'Delete',
                  style: context.bodyMedium?.copyWith(
                    color: context.colorScheme.onSurface.withAlpha(200),
                  ),
                ),
              ),
              PopupMenuItem(
                value: 3,
                child: Text(
                  'Block',
                  style: context.bodyMedium?.copyWith(
                    color: context.colorScheme.onSurface.withAlpha(200),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Obx(() {
                final list = controller.messages;
                if (controller.isLoadingMessages.value && list.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                return ListView.builder(
                  controller: controller.chatScrollController,
                  padding: const EdgeInsets.only(left: 12, right: 12, top: 12),
                  itemCount: list.length,
                  itemBuilder: (ctx, index) {
                    final message = list[index];
                    final previous = index > 0 ? list[index - 1] : null;
                    final widgets = <Widget>[];

                    if (_shouldShowDateSeparator(message, previous)) {
                      widgets.add(_buildSeparator(_formatDate(message.createdAt)));
                    } else if (_shouldShowTimeSeparator(message, previous)) {
                      widgets.add(_buildSeparator(_formatTime(message.createdAt)));
                    }

                    widgets.add(
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          _openSenderProfile(
                            userId: senderId,
                            name: sender?.name ?? message.senderInfo.name,
                            username: sender?.username ?? '',
                            image: sender?.fullImage ?? message.senderInfo.fullImage ?? '',
                          );
                        },
                        child: Padding(
                          padding: EdgeInsets.only(bottom: 8.h),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              CircleAvatar(
                                radius: 20.r,
                                backgroundImage: message.senderInfo.fullImage != null
                                    ? NetworkImage(message.senderInfo.fullImage!)
                                    : AssetImage(Assets.images.dummyProfileImageLogo),
                              ),
                              horizontalSpace(8),
                              Container(
                                constraints: BoxConstraints(
                                  maxWidth: MediaQuery.of(context).size.width * 0.68,
                                ),
                                padding: EdgeInsets.symmetric(
                                  horizontal: 12.w,
                                  vertical: 8.h,
                                ),
                                decoration: BoxDecoration(
                                  color: context.colorScheme.primaryContainer,
                                  border: Border.all(
                                    color: context.colorScheme.outline,
                                  ),
                                  borderRadius: BorderRadius.only(
                                    topLeft: Radius.circular(18.r),
                                    topRight: Radius.circular(18.r),
                                    bottomRight: Radius.circular(18.r),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if ((message.fullImage ?? '').trim().isNotEmpty) ...[
                                      buildChatImage(
                                        message.fullImage!,
                                        MediaQuery.of(context).size.width * 0.58,
                                      ),
                                      if (message.content.trim().isNotEmpty) SizedBox(height: 8.h),
                                    ],
                                    if (message.content.trim().isNotEmpty)
                                      Text(
                                        message.content,
                                        style: context.bodyMedium,
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: widgets,
                    );
                  },
                );
              }),
            ),
            verticalSpace(20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'If you accept, ${sender?.name ?? ''} will be able to call you and may see information like your active status and when you’ve read messages.',
                textAlign: TextAlign.center,
                style: context.bodySmall,
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: senderId == 0
                          ? null
                          : () async {
                        await _blockAndGoBack(senderId);
                      },
                      style: ElevatedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10.r),
                        ),
                        backgroundColor: context.colorScheme.secondaryContainer,
                        elevation: 0,
                      ),
                      child: Text(
                        'Block',
                        style: context.bodyMedium?.copyWith(color: Colors.red),
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Obx(
                          () => ElevatedButton(
                        onPressed: controller.isDeletingRequest.value
                            ? null
                            : () async {
                          if (requestId == 0) return;

                          final deleted = await controller
                              .rejectAndDeleteMessageRequestById(requestId);

                          if (!mounted) return;

                          if (deleted) {
                            if (controller.messageRequests.isEmpty) {
                              Navigator.of(context)
                                  .popUntil((route) => route.isFirst);
                            } else {
                              context.screenPop();
                            }
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10.r),
                          ),
                          backgroundColor: context.colorScheme.secondaryContainer,
                          elevation: 0,
                        ),
                        child: controller.isDeletingRequest.value
                            ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.red,
                          ),
                        )
                            : Text(
                          'Delete',
                          style:
                          context.bodyMedium?.copyWith(color: Colors.red),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10.r),
                        gradient: LinearGradient(
                          colors: [gradientBlue, gradientPurple],
                        ),
                      ),
                      child: Obx(
                            () => ElevatedButton(
                          onPressed: controller.isAcceptingRequest.value
                              ? null
                              : () async {
                            final accepted =
                            await controller.acceptCurrentMessageRequest();

                            if (accepted && mounted) {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const ChatScreen(),
                                ),
                              );
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            disabledBackgroundColor: Colors.transparent,
                          ),
                          child: controller.isAcceptingRequest.value
                              ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                              : Text(
                            'Accept',
                            style: context.bodyMedium?.copyWith(
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}