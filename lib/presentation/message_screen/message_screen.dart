import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/presentation/message_screen/all_message_requests_screen.dart';
import 'package:davebarzz/presentation/message_screen/chat_screen.dart';
import 'package:davebarzz/presentation/message_screen/message_request_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../gen/assets.gen.dart';
import 'bindings/message_binding.dart';
import 'controller/message_controller.dart';

class MessageScreen extends StatefulWidget {
  const MessageScreen({super.key});

  @override
  State<MessageScreen> createState() => _MessageScreenState();
}

class _MessageScreenState extends State<MessageScreen> {
  late final MessageController controller;

  String _formatTrailingTime(DateTime? utcOrLocal) {
    if (utcOrLocal == null) return '';
    final dateTime = utcOrLocal.toLocal();
    final now = DateTime.now();
    final isToday = now.year == dateTime.year &&
        now.month == dateTime.month &&
        now.day == dateTime.day;

    if (isToday) {
      final hour = dateTime.hour.toString().padLeft(2, '0');
      final minute = dateTime.minute.toString().padLeft(2, '0');
      return '$hour:$minute';
    }
    return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
  }

  @override
  void initState() {
    super.initState();

    if (!Get.isRegistered<MessageController>()) {
      MessageBinding().dependencies();
    }

    controller = Get.find<MessageController>();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Text('Messages', style: context.headlineMedium),
            horizontalSpace(30),
            Expanded(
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
                  controller: controller.searchTextController,
                  cursorColor: context.colorScheme.onSurface,
                  onChanged: controller.onSearchChanged,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: 'Search',
                    hintStyle: TextStyle(
                      color: context.theme.hintColor,
                    ),
                    contentPadding: const EdgeInsets.all(12),
                    suffixIcon: controller.searchTextController.text.trim().isEmpty
                        ? null
                        : IconButton(
                      onPressed: () {
                        controller.clearSearch();
                        setState(() {});
                      },
                      icon: const Icon(Icons.close),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        backgroundColor: context.colorScheme.surface,
        scrolledUnderElevation: 0,
      ),
      body: Obx(() {
        final isSearchMode =
            controller.searchTextController.text.trim().isNotEmpty;
        final requests = controller.messageRequests;
        final rooms = controller.chatRooms;
        final results = controller.searchedMessages;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Divider(color: context.colorScheme.outline),
            if (!isSearchMode && requests.isNotEmpty)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 12.w),
                child: GestureDetector(
                  onTap: () async {
                    if (requests.length == 1) {
                      await controller.openMessageRequest(requests.first);
                      if (mounted) {
                        context.screenPush(
                          MessageRequestScreen(request: requests.first),
                        );
                      }
                    } else {
                      context.screenPush(const AllMessageRequestsScreen());
                    }
                  },
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(6.r),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [Color(0XFFFFBD7F), Color(0XFFFBD06C)],
                          ),
                        ),
                        child: const Icon(
                          Icons.email_outlined,
                          color: Color(0XFF8A3707),
                        ),
                      ),
                      horizontalSpace(5),
                      Text(
                        requests.length == 1
                            ? '1 message request'
                            : '${requests.length} message requests',
                        style: context.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 14.h),
              child: Text(isSearchMode ? 'Search Results' : 'All Chat'),
            ),
            Expanded(
              child: isSearchMode
                  ? controller.isSearchingMessages.value
                  ? const Center(child: CircularProgressIndicator())
                  : results.isEmpty
                  ? const Center(child: Text('No messages found'))
                  : ListView.builder(
                itemCount: results.length,
                itemBuilder: (ctx, index) {
                  final message = results[index];
                  final name =
                  controller.getSearchResultName(message);
                  final image =
                  controller.getSearchResultImage(message);
                  final subtitle =
                  controller.buildSearchResultSubtitle(message);
                  final trailingTime =
                  _formatTrailingTime(message.createdAt);

                  return ListTile(
                    leading: CircleAvatar(
                      radius: 24.r,
                      backgroundImage: image != null
                          ? NetworkImage(image)
                          : AssetImage(Assets.images.dummyProfileImageLogo),
                      /*child: image == null
                          ? Text(name.isNotEmpty ? name[0] : '?')
                          : null,*/
                    ),
                    title: Text(
                      name,
                      style: context.headlineMedium
                          ?.copyWith(fontSize: 18),
                    ),
                    subtitle: Text(
                      subtitle,
                      style: context.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Text(
                      trailingTime,
                      style: context.bodySmall,
                    ),
                    onTap: () async {
                      await controller.openChatFromSearch(message);
                      if (mounted) {
                        context.screenPush(const ChatScreen());
                      }
                    },
                  );
                },
              )
                  : controller.isLoadingChats.value && rooms.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                itemCount: rooms.length,
                itemBuilder: (ctx, index) {
                  final room = rooms[index];
                  final otherMember = room.members.firstWhereOrNull(
                        (e) => e.user != controller.currentUserId.value,
                  );

                  final image = otherMember?.userData.fullImage;
                  final name =
                      otherMember?.userData.name ?? room.creatorName;
                  final subtitle = controller.buildChatSubtitle(
                    room: room,
                    otherUserName: name,
                  );

                  final unreadCount = room.readInfo.unreadCount;
                  final trailingTime = _formatTrailingTime(
                    room.lastMessage?.createdAt ?? room.createdAt,
                  );

                  return ListTile(
                    leading: CircleAvatar(
                      radius: 24.r,
                      backgroundImage:
                      image != null ? NetworkImage(image) : AssetImage(Assets.images.dummyProfileImageLogo),
                      /*child: image == null
                          ? Text(name.isNotEmpty ? name[0] : '?')
                          : null,*/
                    ),
                    title: Text(
                      name,
                      style: context.headlineMedium
                          ?.copyWith(fontSize: 18),
                    ),
                    subtitle: Text(
                      subtitle,
                      style: context.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          trailingTime,
                          style: context.bodySmall,
                        ),
                        if (unreadCount > 0) ...[
                          SizedBox(height: 6.h),
                          Container(
                            width: 20.w,
                            height: 20.w,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: Color(0XFF3B82F6),
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              unreadCount > 99
                                  ? '99+'
                                  : '$unreadCount',
                              style: context.bodySmall?.copyWith(
                                color: Colors.white,
                                fontSize: 10.sp,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    onTap: () async {
                      await controller.openChat(room);
                      if (mounted) {
                        context.screenPush(const ChatScreen());
                      }
                    },
                  );
                },
              ),
            ),
          ],
        );
      }),
    );
  }
}