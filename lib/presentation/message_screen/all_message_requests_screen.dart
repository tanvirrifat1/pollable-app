import 'package:davebarzz/config/context_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../gen/assets.gen.dart';
import 'message_request_screen.dart';
import 'controller/message_controller.dart';

class AllMessageRequestsScreen extends StatefulWidget {
  const AllMessageRequestsScreen({super.key});

  @override
  State<AllMessageRequestsScreen> createState() =>
      _AllMessageRequestsScreenState();
}

class _AllMessageRequestsScreenState extends State<AllMessageRequestsScreen> {
  late final MessageController controller;

  String _formatTrailingTime(DateTime? utcOrLocal) {
    if (utcOrLocal == null) return '';
    final dateTime = utcOrLocal.toLocal();
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  @override
  void initState() {
    super.initState();
    controller = Get.find<MessageController>();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'All Messages Request',
          style: context.headlineMedium,
        ),
        backgroundColor: context.colorScheme.surface,
        scrolledUnderElevation: 0,
        leading: GestureDetector(
          onTap: () => context.screenPop(),
          child: const Icon(Icons.arrow_back_ios),
        ),
      ),
      body: Obx(() {
        final requests = controller.messageRequests;

        return ListView.builder(
          itemCount: requests.length,
          itemBuilder: (ctx, index) {
            final request = requests[index];
            final sender = request.senderData;

            return ListTile(
              leading: CircleAvatar(
                radius: 24.r,
                backgroundImage: sender.fullImage != null
                    ? NetworkImage(sender.fullImage!)
                    : AssetImage(Assets.images.dummyProfileImageLogo),
                /*child: sender.fullImage == null
                    ? Text(sender.name.isNotEmpty ? sender.name[0] : '?')
                    : null,*/
              ),
              title: Text(
                sender.name,
                style: context.headlineMedium?.copyWith(fontSize: 18),
              ),
              subtitle: Text(
                'Message request',
                style: context.bodySmall,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _formatTrailingTime(request.createdAt),
                    style: context.bodySmall,
                  ),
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
                      '1',
                      style: context.bodySmall?.copyWith(
                        color: Colors.white,
                        fontSize: 10.sp,
                      ),
                    ),
                  ),
                ],
              ),
              onTap: () async {
                await controller.openMessageRequest(request);
                context.screenPush(
                  MessageRequestScreen(request: request),
                );
              },
            );
          },
        );
      }),
    );
  }
}