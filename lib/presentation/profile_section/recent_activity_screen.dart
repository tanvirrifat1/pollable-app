import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../domain/entities/social/recent_activity_entity.dart';
import 'controller/recent_activity_controller.dart';

class RecentActivityScreen extends StatefulWidget {
  const RecentActivityScreen({super.key});

  @override
  State<RecentActivityScreen> createState() => _RecentActivityScreenState();
}

class _RecentActivityScreenState extends State<RecentActivityScreen> {
  late final RecentActivityController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<RecentActivityController>();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      controller.fetchRecentActivities();
    });
  }

  Future<void> _showDeleteBottomSheet(RecentActivityEntity activity) async {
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
                    'Delete activity',
                    style: ContextExtension(context).textTheme.bodyLarge?.copyWith(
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
      try {
        await controller.deleteActivity(activityId: activity.id);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Activity deleted successfully'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to delete activity'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => context.screenPop(),
          icon: const Icon(Icons.arrow_back_ios_new),
        ),
        title: Text(
          "Recent Activity",
          style: ContextExtension(context).textTheme.headlineMedium,
        ),
        centerTitle: true,
        backgroundColor: context.colorScheme.surface,
        scrolledUnderElevation: 0,
      ),
      body: Column(
        children: [
          Divider(color: context.colorScheme.outline),
          verticalSpace(20),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              if (controller.activities.isEmpty) {
                return Center(
                  child: Text(
                    "No recent activities found",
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
                onRefresh: controller.fetchRecentActivities,
                child: ListView(
                  children: ListTile.divideTiles(
                    context: context,
                    color: context.colorScheme.outline,
                    tiles: controller.activities.map(
                          (activity) => GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _showDeleteBottomSheet(activity),
                        onLongPress: () => _showDeleteBottomSheet(activity),
                        child: ListTile(
                          leading: Icon(
                            _iconForType(activity.type),
                            color: _colorForType(activity.type),
                          ),
                          title: Text(
                            _titleForType(activity),
                            style: ContextExtension(context).textTheme.headlineMedium?.copyWith(
                              fontSize: 18,
                            ),
                          ),
                          subtitle: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                activity.pollTitle ?? activity.content,
                                style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                _timeAgo(activity.createdAt),
                                style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ).toList(),
                ),
              ),
              );
            }),
          ),
        ],
      ),
    );
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'poll_react':
        return Icons.favorite_outlined;
      case 'poll_comment':
        return Icons.messenger_outline;
      case 'poll_vote':
        return Icons.check_circle_outlined;
      default:
        return Icons.notifications_none_outlined;
    }
  }

  Color _colorForType(String type) {
    switch (type) {
      case 'poll_react':
        return Colors.red;
      case 'poll_comment':
        return Colors.green;
      case 'poll_vote':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  String _titleForType(RecentActivityEntity activity) {
    final receiverUsername =
    activity.receiverUsername?.isNotEmpty == true
        ? activity.receiverUsername!
        : 'someone';

    switch (activity.type) {
      case 'poll_react':
        return "You liked @$receiverUsername's poll";
      case 'poll_comment':
        return "You commented on @$receiverUsername's poll";
      case 'poll_vote':
        return "You voted on @$receiverUsername's poll";
      case 'message_request':
        return "Recent activity";
      default:
        return 'Recent activity';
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
}