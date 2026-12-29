import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

import '../../config/colors.dart';
import '../../domain/entities/chat_message_entity.dart';
import '../../domain/usecases/other_profile/get_other_user_profile_usecase.dart';
import '../../domain/usecases/social/follow_user_usecase.dart';
import '../../domain/usecases/social/unfollow_user_usecase.dart';
import '../../gen/assets.gen.dart';
import '../common_widgets/binding/social_follow_binding.dart';
import '../home/binding/other_profile_binding.dart';
import '../home/other_profile_view.dart';
import '../message_screen/controller/message_controller.dart';
import 'bindings/message_binding.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final MessageController controller;
  late final GetOtherUserProfileUsecase getOtherUserProfileUsecase;
  late final FollowUserUseCase followUserUseCase;
  late final UnfollowUserUseCase unfollowUserUseCase;

  final RxBool isChatFollowLoading = false.obs;
  final RxString chatFollowMenuText = 'Follow'.obs;
  final RxBool isChatUserFollowing = false.obs;
  final RxBool chatUserFollowsMe = false.obs;
  final ScrollController _galleryScrollController = ScrollController();
  final Map<int, GlobalKey> _messageKeys = {};

  GlobalKey _messageKey(int id) {
    return _messageKeys.putIfAbsent(id, () => GlobalKey());
  }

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

  void _showDeleteMessageSheet(ChatMessageEntity message) {
    showModalBottomSheet(
      context: context,
      backgroundColor: context.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
            child: Obx(
                  () => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: context.colorScheme.outline,
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                  ),
                  SizedBox(height: 18.h),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                    title: Text(
                      controller.isDeletingMessage.value
                          ? 'Deleting...'
                          : 'Delete Message',
                      style: context.bodyMedium?.copyWith(
                        color: Colors.red,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    onTap: controller.isDeletingMessage.value
                        ? null
                        : () async {
                      Navigator.pop(context);
                      await controller.deleteMessage(message);
                    },
                  ),
                  SizedBox(height: 8.h),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _openOtherUserProfile({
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

  int _getCurrentOtherUserId() {
    final room = controller.selectedRoom.value;

    if (room != null) {
      final other = room.members.firstWhereOrNull(
            (e) => e.user != controller.currentUserId.value,
      );

      return other?.user ?? 0;
    }

    return controller.draftReceiverId.value ?? 0;
  }

  String _getCurrentOtherUserName() {
    final room = controller.selectedRoom.value;

    if (room != null) {
      final other = room.members.firstWhereOrNull(
            (e) => e.user != controller.currentUserId.value,
      );

      return other?.userData.name ?? '';
    }

    return controller.draftReceiverName.value;
  }

  Future<void> _loadChatFollowState() async {
    final userId = _getCurrentOtherUserId();
    if (userId == 0) return;

    try {
      final profile = await getOtherUserProfileUsecase(userId: userId);

      isChatUserFollowing.value = profile.isFollowing;
      chatUserFollowsMe.value = profile.followsMe;

      if (profile.isFollowing) {
        chatFollowMenuText.value = 'Unfollow';
      } else {
        chatFollowMenuText.value = 'Follow';
      }
    } catch (_) {
      chatFollowMenuText.value = 'Follow';
    }
  }

  Future<bool> _confirmChatAction({
    required String title,
    required String message,
    required String action,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(action, style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  void _showChatActionMessage() {
    final text = controller.chatActionMessage.value;
    if (text.isEmpty || !mounted) return;
    controller.chatActionMessage.value = '';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _toggleChatFollow() async {
    final userId = _getCurrentOtherUserId();
    if (userId == 0 || isChatFollowLoading.value) return;

    final wasFollowing = isChatUserFollowing.value;

    try {
      isChatFollowLoading.value = true;

      if (wasFollowing) {
        await unfollowUserUseCase(userId: userId);

        isChatUserFollowing.value = false;
        chatFollowMenuText.value = 'Follow';
      } else {
        await followUserUseCase(userId: userId);

        isChatUserFollowing.value = true;
        chatFollowMenuText.value = 'Unfollow';
      }

      await _loadChatFollowState();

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
      isChatFollowLoading.value = false;
    }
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

  Widget _buildReplyPreview(ChatMessageEntity? reply) {
    if (reply == null) return const SizedBox.shrink();
    return Container(
      margin: EdgeInsets.only(bottom: 6.h),
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            reply.senderInfo.name,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          SizedBox(height: 2.h),
          Text(
            reply.content,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildChatImage(String imageValue, double width) {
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

  Widget _buildMessageBubble(
      ChatMessageEntity message, {
        required bool isMine,
        required bool isHighlighted,
      }) {
    final bubble = AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.68,
      ),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      decoration: BoxDecoration(
        color: isMine ? gradientBlue : context.colorScheme.primaryContainer,
        border: Border.all(
          color: isHighlighted
              ? Colors.amber
              : (isMine
              ? Colors.transparent
              : context.colorScheme.outline),
          width: isHighlighted ? 2 : 1,
        ),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(18.r),
          topRight: Radius.circular(18.r),
          bottomLeft: Radius.circular(isMine ? 18.r : 0),
          bottomRight: Radius.circular(isMine ? 0 : 18.r),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (message.replyToData != null)
            Container(
              margin: EdgeInsets.only(bottom: 6.h),
              padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
              decoration: BoxDecoration(
                color: isMine
                    ? Colors.white.withOpacity(0.18)
                    : Colors.black.withOpacity(0.06),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.replyToData!.sender,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: isMine
                          ? Colors.white
                          : context.colorScheme.onSurface,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    message.replyToData!.content,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isMine
                          ? Colors.white
                          : context.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          if (message.hasImage) ...[
            _buildChatImage(
              message.fullImage!,
              MediaQuery.of(context).size.width * 0.52,
            ),
            if (message.hasText) SizedBox(height: 8.h),
          ],
          if (message.hasText)
            Text(
              message.content,
              style: context.bodyMedium?.copyWith(
                color: isMine ? Colors.white : null,
              ),
            ),
        ],
      ),
    );

    if (isMine) {
      return Padding(
        padding: EdgeInsets.only(left: 70.w, right: 14.w, bottom: 8.h),
        child: GestureDetector(
          onHorizontalDragEnd: (_) => controller.setReplyMessage(message),
          onLongPress: () => _showDeleteMessageSheet(message),
          child: Align(alignment: Alignment.centerRight, child: bubble),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.only(left: 14.w, right: 70.w, bottom: 8.h),
      child: GestureDetector(
        onTap: () {
          final room = controller.selectedRoom.value;
          final other = room?.members.firstWhereOrNull(
                (e) => e.user != controller.currentUserId.value,
          );

          final userId = other?.user ?? controller.draftReceiverId.value ?? message.sender;
          final name = other?.userData.name ?? message.senderInfo.name;
          final username =
              other?.userData.username ?? controller.draftReceiverUsername.value;
          final image =
              other?.userData.fullImage ?? message.senderInfo.fullImage ?? '';

          _openOtherUserProfile(
            userId: userId,
            name: name,
            username: username,
            image: image,
          );
        },
        onHorizontalDragEnd: (_) => controller.setReplyMessage(message),
        onLongPress: () => _showDeleteMessageSheet(message),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            CircleAvatar(
              radius: 20.r,
              backgroundImage: message.senderInfo.fullImage != null
                  ? NetworkImage(message.senderInfo.fullImage!)
                  : AssetImage(Assets.images.dummyProfileImageLogo),
              /*child: message.senderInfo.fullImage == null
                  ? Text(
                message.senderInfo.name.isNotEmpty
                    ? message.senderInfo.name[0]
                    : '?',
              )
                  : null,*/
            ),
            horizontalSpace(8),
            Flexible(child: bubble),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();

    if (!Get.isRegistered<MessageController>()) {
      MessageBinding().dependencies();
    }

    controller = Get.find<MessageController>();

    OtherProfileBinding().dependencies();
    SocialFollowBinding().dependencies();

    getOtherUserProfileUsecase = Get.find<GetOtherUserProfileUsecase>();
    followUserUseCase = Get.find<FollowUserUseCase>();
    unfollowUserUseCase = Get.find<UnfollowUserUseCase>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadChatFollowState();
    });

    _galleryScrollController.addListener(() {
      if (_galleryScrollController.position.pixels >=
          _galleryScrollController.position.maxScrollExtent - 300) {
        controller.loadMoreImagesFromSelectedAlbum();
      }
    });
  }

  @override
  void dispose() {
    _galleryScrollController.dispose();
    super.dispose();
  }

  void _openGalleryBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) {
        controller.prepareGallerySheet();

        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.62,
            child: Obx(() {
              if (controller.isLoadingGallery.value) {
                return const Center(child: CircularProgressIndicator());
              }

              final albums = controller.galleryAlbums;
              final assets = controller.galleryAssets;

              if (albums.isEmpty && assets.isEmpty) {
                return Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    child: Text(
                      'Could not load gallery. Please allow photo access from settings.',
                      textAlign: TextAlign.center,
                      style: context.bodyMedium,
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  SizedBox(height: 12.h),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14.w),
                    child: Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 42.h,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: albums.length,
                              separatorBuilder: (_, __) => SizedBox(width: 8.w),
                              itemBuilder: (context, index) {
                                final album = albums[index];
                                final selected =
                                    controller.selectedAlbum.value?.id == album.id;

                                return GestureDetector(
                                  onTap: () async {
                                    await controller.loadImagesFromAlbum(album);
                                  },
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 12.w,
                                      vertical: 10.h,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? context.colorScheme.primaryContainer
                                          : context.colorScheme.surface,
                                      borderRadius: BorderRadius.circular(20.r),
                                      border: Border.all(
                                        color: selected
                                            ? context.colorScheme.primary
                                            : context.colorScheme.outline,
                                      ),
                                    ),
                                    child: Center(
                                      child: Text(
                                        album.name,
                                        style: context.bodySmall,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        GestureDetector(
                          onTap: () async {
                            Navigator.pop(context);
                            await controller.openCameraAndEdit();
                          },
                          child: Container(
                            width: 42.w,
                            height: 42.w,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: context.colorScheme.primaryContainer,
                              border: Border.all(
                                color: context.colorScheme.outline,
                              ),
                            ),
                            child: const Icon(Icons.camera_alt_outlined),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 12.h),
                  Expanded(
                    child: assets.isEmpty
                        ? const Center(child: Text('No images found'))
                        : GridView.builder(
                      controller: _galleryScrollController,
                      padding: EdgeInsets.all(12.r),
                      itemCount: assets.length +
                          (controller.isLoadingMoreGallery.value ? 1 : 0),
                      gridDelegate:
                      SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 8.w,
                        mainAxisSpacing: 8.h,
                      ),
                      itemBuilder: (context, index) {
                        if (index >= assets.length) {
                          return const Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            ),
                          );
                        }

                        final asset = assets[index];

                        return GestureDetector(
                          onTap: () async {
                            await controller.selectGalleryAsset(asset);
                            if (mounted) {
                              Navigator.pop(context);
                            }
                          },
                          child: Obx(() {
                            final isSelected =
                                controller.selectedGalleryAsset.value?.id ==
                                    asset.id;

                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12.r),
                                  child: Image(
                                    image: AssetEntityImageProvider(
                                      asset,
                                      isOriginal: false,
                                      thumbnailSize:
                                      const ThumbnailSize.square(300),
                                    ),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                if (isSelected)
                                  Container(
                                    decoration: BoxDecoration(
                                      borderRadius:
                                      BorderRadius.circular(12.r),
                                      border: Border.all(
                                        color: context.colorScheme.primary,
                                        width: 3,
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          }),
                        );
                      },
                    ),
                  ),
                ],
              );
            }),
          ),
        );
      },
    );
  }

  Widget _buildSelectedImagePreview() {
    return Obx(() {
      final file = controller.selectedImageFile.value;
      if (file == null) return const SizedBox.shrink();

      return Container(
        margin: EdgeInsets.only(left: 14.w, right: 14.w, bottom: 10.h),
        padding: EdgeInsets.all(8.r),
        decoration: BoxDecoration(
          color: context.colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: context.colorScheme.outline),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10.r),
              child: Image.file(
                file,
                width: 64.w,
                height: 64.w,
                fit: BoxFit.cover,
              ),
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                '1 image selected',
                style: context.bodyMedium,
              ),
            ),
            IconButton(
              onPressed: _openGalleryBottomSheet,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              onPressed: controller.clearSelectedImage,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildBlockedSection(String name) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 18.h),
      child: Column(
        children: [
          Text(
            "You blocked $name. Unblock to send messages.",
            textAlign: TextAlign.center,
            style: context.bodyMedium,
          ),
          SizedBox(height: 8.h),
          GestureDetector(
            onTap: () async {
              await controller.unblockCurrentChatUser();
            },
            child: Obx(
                  () => Text(
                controller.isBlockingUser.value ? 'Unblocking...' : 'Unblock',
                style: context.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final room = controller.selectedRoom.value;
      final other = room?.members.firstWhereOrNull(
            (e) => e.user != controller.currentUserId.value,
      );

      final otherUserId = room != null
          ? (other?.user ?? 0)
          : (controller.draftReceiverId.value ?? 0);

      final otherName = room != null
          ? (other?.userData.name ?? '')
          : controller.draftReceiverName.value;

      final otherUsername = room != null
          ? (other?.userData.username ?? '')
          : controller.draftReceiverUsername.value;

      final otherImage = room != null
          ? other?.userData.fullImage
          : (controller.draftReceiverImage.value.isEmpty
          ? null
          : controller.draftReceiverImage.value);

      WidgetsBinding.instance.addPostFrameCallback((_) {
        final userId = _getCurrentOtherUserId();
        if (userId != 0) {
          _loadChatFollowState();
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
                    _openOtherUserProfile(
                      userId: otherUserId,
                      name: otherName,
                      username: otherUsername,
                      image: otherImage ?? '',
                    );
                  },
                  child: CircleAvatar(
                    radius: 20.r,
                    backgroundImage: otherImage != null ? NetworkImage(otherImage) : AssetImage(Assets.images.dummyProfileImageLogo),
                    /*child: otherImage == null
                        ? Text(otherName.isNotEmpty ? otherName.substring(0, 1) : '?')
                        : null,*/
                  ),
                ),
              ],
            ),
          ),
          title: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              _openOtherUserProfile(
                userId: otherUserId,
                name: otherName,
                username: otherUsername,
                image: otherImage ?? '',
              );
            },
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  otherName,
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
                  _openOtherUserProfile(
                    userId: otherUserId,
                    name: otherName,
                    username: otherUsername,
                    image: otherImage ?? '',
                  );
                } else if (value == 1) {
                  await _toggleChatFollow();
                } else if (value == 2) {
                  if (controller.isCurrentChatBlocked.value) {
                    await controller.unblockCurrentChatUser();
                  } else {
                    final confirmed = await _confirmChatAction(
                      title: 'Block $otherName?',
                      message:
                          'They won\'t be able to message you, and any pending message requests between you will be removed.',
                      action: 'Block',
                    );
                    if (!confirmed) return;
                    await controller.blockCurrentChatUser();
                  }
                  _showChatActionMessage();
                } else if (value == 3) {
                  final confirmed = await _confirmChatAction(
                    title: 'Delete this chat?',
                    message:
                        'The whole conversation will be deleted for both of you. This can\'t be undone.',
                    action: 'Delete',
                  );
                  if (!confirmed) return;
                  final deleted = await controller.deleteCurrentChat();
                  _showChatActionMessage();
                  if (deleted && mounted) {
                    context.screenPop();
                  }
                }
              },
              itemBuilder: (BuildContext context) => [
                PopupMenuItem(
                  value: 1,
                  child: Obx(
                        () => Text(
                      isChatFollowLoading.value ? 'Please wait...' : chatFollowMenuText.value,
                      style: context.bodyMedium?.copyWith(
                        color: context.colorScheme.onSurface.withAlpha(200),
                      ),
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: 2,
                  child: Text(
                    controller.isCurrentChatBlocked.value ? 'Unblock' : 'Block',
                    style: context.bodyMedium?.copyWith(
                      color: context.colorScheme.onSurface.withAlpha(200),
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: 3,
                  child: Text(
                    controller.isDeletingChat.value ? 'Deleting...' : 'Delete',
                    style: context.bodyMedium?.copyWith(
                      color: Colors.red,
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
                  if (list.isEmpty && controller.selectedRoom.value == null) {
                    return const SizedBox.shrink();
                  }

                  return ListView.builder(
                    controller: controller.chatScrollController,
                    padding: EdgeInsets.only(top: 12.h, bottom: 8.h),
                    itemCount: list.length,
                    itemBuilder: (ctx, index) {
                      final message = list[index];
                      final previous = index > 0 ? list[index - 1] : null;
                      final isMine = controller.isMine(message);
                      final isHighlighted =
                          controller.highlightedMessageId.value == message.id;
                      final widgets = <Widget>[];

                      if (controller.shouldShowDateSeparator(message, previous)) {
                        widgets.add(_buildSeparator(_formatDate(message.createdAt)));
                      } else if (controller.shouldShowTimeSeparator(
                        message,
                        previous,
                      )) {
                        widgets.add(_buildSeparator(_formatTime(message.createdAt)));
                      }

                      if (controller.unreadDividerMessageId.value == message.id) {
                        widgets.add(
                          Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 14.w,
                              vertical: 10.h,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Divider(
                                    color: context.colorScheme.outline,
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 8.w),
                                  child: Text(
                                    'Unread messages',
                                    style: context.bodySmall?.copyWith(
                                      color: Colors.grey,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Divider(
                                    color: context.colorScheme.outline,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      if (controller.pendingScrollMessageId.value == message.id) {
                        WidgetsBinding.instance.addPostFrameCallback((_) async {
                          final itemContext = _messageKey(message.id).currentContext;
                          if (itemContext != null) {
                            await Scrollable.ensureVisible(
                              itemContext,
                              duration: const Duration(milliseconds: 350),
                              curve: Curves.easeInOut,
                              alignment: 0.3,
                            );
                            controller.flashHighlightedMessage(message.id);
                            controller.clearPendingScrollMessage();
                          }
                        });
                      }

                      widgets.add(
                        Container(
                          key: _messageKey(message.id),
                          child: _buildMessageBubble(
                            message,
                            isMine: isMine,
                            isHighlighted: isHighlighted,
                          ),
                        ),
                      );

                      if (index == list.length - 1 && isMine) {
                        widgets.add(
                          Padding(
                            padding: EdgeInsets.only(
                              right: 16.w,
                              top: 2.h,
                              bottom: 6.h,
                            ),
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                controller.getSeenStatus(),
                                style: context.bodySmall?.copyWith(
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          ),
                        );
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: widgets,
                      );
                    },
                  );
                }),
              ),
              if (controller.isCurrentChatBlocked.value)
                _buildBlockedSection(otherName)
              else ...[
                Obx(() => controller.replyMessage.value == null
                    ? const SizedBox.shrink()
                    : Container(
                  width: double.infinity,
                  margin: EdgeInsets.symmetric(horizontal: 14.w),
                  padding: EdgeInsets.symmetric(
                    horizontal: 12.w,
                    vertical: 10.h,
                  ),
                  decoration: BoxDecoration(
                    color: context.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(color: context.colorScheme.outline),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildReplyPreview(
                          controller.replyMessage.value,
                        ),
                      ),
                      IconButton(
                        onPressed: controller.clearReplyMessage,
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                )),
                _buildSelectedImagePreview(),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 18.h),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 12.w),
                          decoration: BoxDecoration(
                            border: Border.all(color: context.colorScheme.outline),
                            borderRadius: BorderRadius.circular(20.r),
                          ),
                          child: Theme(
                            data: Theme.of(context).copyWith(
                              inputDecorationTheme: const InputDecorationTheme(
                                border: InputBorder.none,
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: controller.messageTextController,
                                    decoration: const InputDecoration(
                                      hintText: 'Send Message',
                                      border: InputBorder.none,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                  style: IconButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    tapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: _openGalleryBottomSheet,
                                  icon: const Icon(Icons.image),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 12.w),
                      GestureDetector(
                        onTap: controller.isSendingInitialMessageRequest.value
                            ? null
                            : controller.sendCurrentMessage,
                        child: Container(
                          width: 40.w,
                          height: 40.h,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              colors: [gradientBlue, gradientPurple],
                            ),
                          ),
                          child: Transform.rotate(
                            angle: 315 * 3.14 / 180,
                            child: Icon(
                              Icons.send_outlined,
                              color: Colors.white,
                              size: 18.r,
                            ),
                          ),
                        ),
                      )
                    ],
                  ),
                ),
              ]
            ],
          ),
        ),
      );
    });
  }
}