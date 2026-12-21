import 'package:davebarzz/services/http_json_body.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../config/api_constants.dart';
import '../../config/colors.dart';
import '../../config/context_extension.dart';
import '../../domain/entities/notification_entity.dart';
import '../../gen/assets.gen.dart';
import '../../services/secure_storage_service.dart';
import '../common_widgets/bottom_nav_controller.dart';
import '../message_screen/bindings/message_binding.dart';
import '../message_screen/chat_screen.dart';
import '../message_screen/controller/message_controller.dart';
import '../message_screen/message_request_screen.dart';
import 'binding/other_profile_binding.dart';
import 'controller/notification_navigation_controller.dart';
import 'controller/notifications_controller.dart';
import 'home.dart';
import 'other_profile_view.dart';

class NotificationsView extends StatelessWidget {
  const NotificationsView({super.key});

  static final Set<int> _handledMentionNotificationIds = <int>{};
  static final Set<int> _processingMentionNotificationIds = <int>{};

  Future<void> _handleNotificationTap(
      BuildContext context,
      NotificationsController controller,
      NotificationEntity item,
      ) async {
    await controller.markAsRead(item);

    if (!context.mounted) return;

    switch (item.notificationType) {
      case 'follow':
        _openOtherProfile(context, item);
        return;

      case 'follow_request':
        _openFollowRequestProfile(context, item);
        return;

      case 'message_request':
      case 'message_request_accepted':
        await _openMessageRequestOrChat(context, item);
        return;

      case 'poll_vote':
      case 'poll_comment':
      case 'poll_react':
        _openPollInHome(context, item);
        return;

      case 'mention':
        await _handleMentionNotificationTap(context, item);
        return;

      case 'poll_report':
        _showReportPopup(context, item);
        return;

      default:
        return;
    }
  }

  void _openFollowRequestProfile(BuildContext context, NotificationEntity item) {
    final userId = item.fromUserId;
    final relationshipId = item.relationshipId;

    if (userId == null || userId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Follow request user data not found'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (relationshipId == null || relationshipId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Follow request relationship data not found'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    OtherProfileBinding().dependencies();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OtherProfileView(
          userId: userId,
          userName: item.fromUserName ?? '',
          userHandle: _formatHandle(item.fromUsername),
          profileImageUrl: item.fromUserImage ?? '',
          followRequestRelationshipId: relationshipId,
        ),
      ),
    );
  }

  Future<void> _handleMentionNotificationTap(
      BuildContext context,
      NotificationEntity item,
      ) async {
    final pollId = item.pollId;

    if (pollId == null || pollId == 0) return;

    if (_handledMentionNotificationIds.contains(item.id)) {
      _openPollInHome(context, item);
      return;
    }

    await _showMentionActionPopup(context, item);
  }

  Future<bool> _submitMentionTagAction({
    required int pollId,
    required String action,
  }) async {
    try {
      final token = await SecureStorageService().getAccessToken();

      if (token == null || token.isEmpty) {
        throw Exception('Access token not found');
      }

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}/polls/$pollId/tag-people/action/',
      );

      final client = HttpClient();

      try {
        final request = await client.postUrl(uri);
        request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
        request.headers.set(HttpHeaders.acceptHeader, 'application/json');
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

        writeJsonBody(request, 
          jsonEncode({
            'action': action,
          }),
        );

        final response = await request.close();
        final body = await response.transform(utf8.decoder).join();

        if (response.statusCode >= 200 && response.statusCode < 300) {
          if (body.isEmpty) return true;

          final decoded = jsonDecode(body);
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

  Future<void> _showMentionActionPopup(
      BuildContext context,
      NotificationEntity item,
      ) async {
    final pollId = item.pollId;
    if (pollId == null || pollId == 0) return;

    final taggedByName = item.fromUserName ?? item.fromUsername ?? 'Someone';
    final taggedByImage = item.fromUserImage ?? '';
    final pollTitle = item.pollTitle ?? item.body;

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        bool isSubmitting = false;
        String selectedAction = '';

        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> submitAction(String action) async {
              if (isSubmitting) return;
              if (_processingMentionNotificationIds.contains(item.id)) return;

              setModalState(() {
                isSubmitting = true;
                selectedAction = action;
              });

              _processingMentionNotificationIds.add(item.id);

              final success = await _submitMentionTagAction(
                pollId: pollId,
                action: action,
              );

              _processingMentionNotificationIds.remove(item.id);

              if (!context.mounted) return;

              setModalState(() {
                isSubmitting = false;
                selectedAction = '';
              });

              if (!success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      action == 'approve'
                          ? 'Failed to approve tag'
                          : 'Failed to reject tag',
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
                return;
              }

              _handledMentionNotificationIds.add(item.id);

              Navigator.pop(dialogContext);

              if (!context.mounted) return;

              if (action == 'approve') {
                _openPollInHome(context, item);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Tag rejected successfully'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            }

            return Dialog(
              backgroundColor: context.themeData.scaffoldBackgroundColor,
              insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18.r),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(18.w, 18.h, 18.w, 16.h),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 44.w,
                      height: 4.h,
                      decoration: BoxDecoration(
                        color: context.colorScheme.onSurface.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                    ),

                    SizedBox(height: 18.h),

                    Row(
                      children: [
                        CircleAvatar(
                          radius: 24.r,
                          backgroundImage: taggedByImage.trim().isNotEmpty
                              ? NetworkImage(taggedByImage.trim())
                              : AssetImage(Assets.images.dummyProfileImageLogo),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                taggedByName,
                                style: ContextExtension(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              SizedBox(height: 2.h),
                              Text(
                                'Tagged you in a poll',
                                style: ContextExtension(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                  color: context.colorScheme.onSurface
                                      .withOpacity(0.58),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    SizedBox(height: 18.h),

                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(14.r),
                      decoration: BoxDecoration(
                        color: context.colorScheme.primaryContainer.withOpacity(0.45),
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: context.colorScheme.outline.withOpacity(0.5),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Poll',
                            style: ContextExtension(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 8.h),
                          Text(
                            pollTitle.trim().isEmpty
                                ? 'No poll title found.'
                                : pollTitle.trim(),
                            style: ContextExtension(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                              height: 1.35,
                            ),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),

                    SizedBox(height: 18.h),

                    Text(
                      'Do you want to approve this tag?',
                      style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),

                    SizedBox(height: 18.h),

                    Row(
                      children: [
                        Expanded(
                          child: GestureDetector(
                            onTap: isSubmitting
                                ? null
                                : () => submitAction('reject'),
                            child: Container(
                              height: 46.h,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10.r),
                                border: Border.all(
                                  color: Colors.red.withOpacity(0.8),
                                ),
                              ),
                              child: isSubmitting && selectedAction == 'reject'
                                  ? SizedBox(
                                width: 18.r,
                                height: 18.r,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                                  : Text(
                                'Reject',
                                style: ContextExtension(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(
                                  color: Colors.red,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),

                        SizedBox(width: 12.w),

                        Expanded(
                          child: GestureDetector(
                            onTap: isSubmitting
                                ? null
                                : () => submitAction('approve'),
                            child: Container(
                              height: 46.h,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10.r),
                                gradient: const LinearGradient(
                                  colors: [gradientBlue, gradientPurple],
                                ),
                              ),
                              child: isSubmitting && selectedAction == 'approve'
                                  ? SizedBox(
                                width: 18.r,
                                height: 18.r,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                                  : Text(
                                'Approve',
                                style: ContextExtension(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _openOtherProfile(BuildContext context, NotificationEntity item) {
    final userId = item.fromUserId;

    if (userId == null || userId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Follower profile data not found in this notification'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    OtherProfileBinding().dependencies();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OtherProfileView(
          userId: userId,
          userName: item.fromUserName ?? '',
          userHandle: _formatHandle(item.fromUsername),
          profileImageUrl: item.fromUserImage ?? '',
        ),
      ),
    );
  }

  Future<void> _openMessageRequestOrChat(
      BuildContext context,
      NotificationEntity item,
      ) async {
    final userId = item.fromUserId;
    if (userId == null || userId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This conversation is no longer available'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    MessageBinding().dependencies();

    final messageController = Get.find<MessageController>();

    final result = await messageController.openConversationFromProfile(
      userId: userId,
      name: item.fromUserName ?? '',
      username: _formatHandle(item.fromUsername),
      image: item.fromUserImage ?? '',
    );

    if (!context.mounted) return;

    if (result == ProfileMessageOpenType.messageRequest) {
      context.screenPush(
        MessageRequestScreen(
          request: messageController.selectedMessageRequest.value,
        ),
      );
    } else {
      context.screenPush(const ChatScreen());
    }
  }

  void _openPollInHome(BuildContext context, NotificationEntity item) {
    final pollId = item.pollId;
    if (pollId == null || pollId == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This poll is no longer available'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NotificationSinglePollScreen(
          pollId: pollId,
        ),
      ),
    );
  }

  String _formatHandle(String? username) {
    final value = (username ?? '').trim();
    if (value.isEmpty) return '';
    return value.startsWith('@') ? value : '@$value';
  }

  void _showReportPopup(BuildContext context, NotificationEntity item) {
    final reporterName = item.fromUserName ?? 'Unknown user';
    final reporterImage = item.fromUserImage ?? '';
    final reportText = (item.reportText ?? item.body).trim();

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) {
        return Dialog(
          backgroundColor: context.themeData.scaffoldBackgroundColor,
          insetPadding: EdgeInsets.symmetric(horizontal: 24.w),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18.r),
          ),
          child: Padding(
            padding: EdgeInsets.fromLTRB(18.w, 18.h, 18.w, 16.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: context.colorScheme.onSurface.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                ),
                SizedBox(height: 18.h),

                Row(
                  children: [
                    CircleAvatar(
                      radius: 24.r,
                      backgroundImage: reporterImage.trim().isNotEmpty
                          ? NetworkImage(reporterImage.trim())
                          : AssetImage(Assets.images.dummyProfileImageLogo),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            reporterName,
                            style: ContextExtension(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 2.h),
                          Text(
                            'Reported your poll',
                            style: ContextExtension(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                              color: context.colorScheme.onSurface
                                  .withOpacity(0.58),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                SizedBox(height: 18.h),

                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(14.r),
                  decoration: BoxDecoration(
                    color: context.colorScheme.primaryContainer.withOpacity(0.45),
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(
                      color: context.colorScheme.outline.withOpacity(0.5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Report',
                        style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      Text(
                        reportText.isEmpty ? 'No report details found.' : reportText,
                        style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 18.h),

                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: double.infinity,
                    padding: EdgeInsets.symmetric(vertical: 12.h),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10.r),
                      gradient: const LinearGradient(
                        colors: [gradientBlue, gradientPurple],
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Okay',
                      style: ContextExtension(context).textTheme.titleSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<NotificationsController>();

    return Scaffold(
      backgroundColor: context.themeData.scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 14.h),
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
                  Expanded(
                    child: Center(
                      child: Text(
                        'Notifications',
                        style: ContextExtension(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 18.sp,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 20.w),
                ],
              ),
            ),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value && controller.notifications.isEmpty) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (controller.notifications.isEmpty) {
                  return Center(
                    child: Text(
                      'No notifications found',
                      style: ContextExtension(context).textTheme.bodyMedium,
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: controller.fetchLatestNotifications,
                  child: ListView.separated(
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    itemCount: controller.notifications.length,
                    separatorBuilder: (_, __) => Container(
                      width: double.infinity,
                      height: 1.h,
                      color: context.colorScheme.onSurface.withOpacity(0.12),
                    ),
                    itemBuilder: (context, index) {
                      final item = controller.notifications[index];
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _handleNotificationTap(context, controller, item),
                        onLongPress: () async {
                          final result = await showModalBottomSheet<String>(
                            context: context,
                            backgroundColor: context.themeData.scaffoldBackgroundColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(
                                top: Radius.circular(18.r),
                              ),
                            ),
                            builder: (_) {
                              return SafeArea(
                                child: Padding(
                                  padding: EdgeInsets.symmetric(vertical: 10.h),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ListTile(
                                        leading: const Icon(
                                          Icons.delete_outline_rounded,
                                          color: Colors.red,
                                        ),
                                        title: Text(
                                          'Delete notification',
                                          style: ContextExtension(context)
                                              .textTheme
                                              .bodyLarge
                                              ?.copyWith(
                                            color: Colors.red,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        onTap: () => Navigator.pop(context, 'delete'),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );

                          if (result == 'delete') {
                            final success = await controller.deleteNotification(item);

                            if (context.mounted && !success) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Failed to delete notification'),
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          }
                        },
                        child: _NotificationTile(item: item),
                      );
                    },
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

class _NotificationTile extends StatelessWidget {
  final NotificationEntity item;

  const _NotificationTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 14.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _NotificationLeading(item: item),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: item.title,
                        style: ContextExtension(context).textTheme.bodyLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 15.sp,
                        ),
                      ),
                      if (item.body.trim().isNotEmpty)
                        TextSpan(
                          text: " ${item.body}",
                          style: ContextExtension(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w400,
                            fontSize: 15.sp,
                          ),
                        ),
                    ],
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if ((item.pollTitle ?? '').trim().isNotEmpty) ...[
                  SizedBox(height: 3.h),
                  Text(
                    item.pollTitle!,
                    style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                      color: context.colorScheme.onSurface.withOpacity(0.65),
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                SizedBox(height: 6.h),
                Text(
                  _timeAgo(item.createdAt),
                  style: ContextExtension(context).textTheme.bodySmall?.copyWith(
                    color: context.colorScheme.onSurface.withOpacity(0.55),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 10.w),
          if (!item.isRead)
            Padding(
              padding: EdgeInsets.only(top: 4.h),
              child: Container(
                width: 9.r,
                height: 9.r,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0xFF24C36A),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _NotificationLeading extends StatelessWidget {
  final NotificationEntity item;

  const _NotificationLeading({required this.item});

  @override
  Widget build(BuildContext context) {
    final profileImageUrl = item.fromUserImage?.trim() ?? '';

    return Stack(
      clipBehavior: Clip.none,
      children: [
        CircleAvatar(
          radius: 22.r,
          backgroundImage: profileImageUrl.isNotEmpty
              ? NetworkImage(profileImageUrl)
              : AssetImage(Assets.images.dummyProfileImageLogo),
        ),
        Positioned(
          right: -2.w,
          bottom: -2.h,
          child: Container(
            width: 20.r,
            height: 20.r,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _badgeBackground(item.notificationType),
              border: Border.all(
                color: context.themeData.scaffoldBackgroundColor,
                width: 2,
              ),
            ),
            child: Icon(
              _badgeIcon(item.notificationType),
              size: 11.r,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

IconData _badgeIcon(String type) {
  switch (type) {
    case 'poll_react':
      return Icons.favorite;
    case 'poll_comment':
      return Icons.chat_bubble_outline_rounded;
    case 'poll_vote':
      return Icons.how_to_vote_rounded;
    case 'mention':
      return Icons.alternate_email_rounded;
    case 'new_message':
      return Icons.mail_outline_rounded;
    case 'follow_request':
      return Icons.person_add_alt_1_rounded;
    default:
      return Icons.notifications_none_rounded;
  }
}

Color _badgeBackground(String type) {
  switch (type) {
    case 'poll_react':
      return const Color(0xFFFF4775);
    case 'poll_comment':
      return const Color(0xFF2ECC71);
    case 'poll_vote':
      return const Color(0xFF8B5CF6);
    case 'new_message':
      return const Color(0xFF5B8CFF);
    case 'follow_request':
      return const Color(0xFF4F7BFF);
    default:
      return const Color(0xFF5B8CFF);
  }
}

IconData _fallbackIcon(String type) {
  switch (type) {
    case 'new_message':
      return Icons.mail_outline_rounded;
    case 'poll_react':
      return Icons.favorite_border_rounded;
    case 'poll_comment':
      return Icons.chat_bubble_outline_rounded;
    case 'poll_vote':
      return Icons.how_to_vote_rounded;
    default:
      return Icons.notifications_none_rounded;
  }
}

Color _fallbackIconColor(String type) {
  switch (type) {
    case 'poll_react':
      return const Color(0xFFFF4775);
    case 'poll_comment':
      return const Color(0xFF2ECC71);
    case 'poll_vote':
      return const Color(0xFF8B5CF6);
    case 'new_message':
      return const Color(0xFF5B8CFF);
    default:
      return const Color(0xFF5B8CFF);
  }
}

String _timeAgo(DateTime dateTime) {
  final difference = DateTime.now().difference(dateTime);

  if (difference.inSeconds < 60) return 'Just now';
  if (difference.inMinutes < 60) {
    return '${difference.inMinutes} minute${difference.inMinutes > 1 ? 's' : ''} ago';
  }
  if (difference.inHours < 24) {
    return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
  }
  if (difference.inDays < 7) {
    return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
  }
  final weeks = (difference.inDays / 7).floor();
  if (weeks < 5) {
    return '$weeks week${weeks > 1 ? 's' : ''} ago';
  }
  final months = (difference.inDays / 30).floor();
  if (months < 12) {
    return '$months month${months > 1 ? 's' : ''} ago';
  }
  final years = (difference.inDays / 365).floor();
  return '$years year${years > 1 ? 's' : ''} ago';
}