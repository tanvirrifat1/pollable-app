import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/presentation/common_widgets/common_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../data/providers/chat_block_provider.dart';
import '../../gen/assets.gen.dart';
import '../../services/secure_storage_service.dart';

class BlockedUsersScreen extends StatefulWidget {
  const BlockedUsersScreen({super.key});

  @override
  State<BlockedUsersScreen> createState() => _BlockedUsersScreenState();
}

class _BlockedUsersScreenState extends State<BlockedUsersScreen> {
  late final ChatBlockProvider chatBlockProvider;

  bool isLoading = true;
  final Set<int> unblockingUserIds = <int>{};
  List<Map<String, dynamic>> blockedUsers = [];

  @override
  void initState() {
    super.initState();

    if (!Get.isRegistered<SecureStorageService>()) {
      Get.put(SecureStorageService(), permanent: true);
    }

    if (!Get.isRegistered<ChatBlockProvider>()) {
      Get.put(
        ChatBlockProvider(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
        permanent: true,
      );
    }

    chatBlockProvider = Get.find<ChatBlockProvider>();
    _fetchBlockedUsers();
  }

  Future<void> _fetchBlockedUsers() async {
    setState(() {
      isLoading = true;
    });

    try {
      final response = await chatBlockProvider.getBlockedUsers();

      if (response.statusCode == 200 && response.body != null) {
        final body = response.body;

        if (body is Map<String, dynamic>) {
          final data = body['data'];
          if (data is Map<String, dynamic>) {
            final blocks = data['blocks'];
            if (blocks is List) {
              blockedUsers = blocks
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList();
            } else {
              blockedUsers = [];
            }
          } else {
            blockedUsers = [];
          }
        } else {
          blockedUsers = [];
        }
      } else {
        blockedUsers = [];
      }
    } catch (_) {
      blockedUsers = [];
    }

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> _unblockUser(Map<String, dynamic> blockedItem) async {
    final userId = blockedItem['blocked_user'];
    if (userId is! int) return;

    setState(() {
      unblockingUserIds.add(userId);
    });

    try {
      final response = await chatBlockProvider.unblockUser(userId);

      if (response.statusCode == 200 || response.statusCode == 201) {
        blockedUsers.removeWhere((e) => e['blocked_user'] == userId);
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        unblockingUserIds.remove(userId);
      });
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
          "Blocked Users",
          style: ContextExtension(context).textTheme.headlineMedium,
        ),
        centerTitle: true,
        backgroundColor: context.colorScheme.surface,
        scrolledUnderElevation: 0,
      ),
      body: Column(
        children: [
          Divider(color: context.colorScheme.outline),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 18.w),
            child: Text(
              "When you block someone, they can't message you or send you message requests. They won't be notified that you blocked them.",
              textAlign: TextAlign.left,
              style: ContextExtension(context).textTheme.bodySmall,
            ),
          ),
          verticalSpace(20),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : blockedUsers.isEmpty
                ? Center(
              child: Text(
                "No blocked users found",
                style: ContextExtension(context).textTheme.bodyMedium,
              ),
            )
                : RefreshIndicator(
              onRefresh: _fetchBlockedUsers,
              child: ListView.builder(
                itemCount: blockedUsers.length,
                itemBuilder: (context, index) {
                  final blockedItem = blockedUsers[index];
                  final blockedUser =
                  blockedItem['blocked_user_data'] as Map<String, dynamic>?;

                  final userId = blockedItem['blocked_user'] as int? ?? 0;
                  final name = blockedUser?['name']?.toString() ?? '';
                  final username =
                      blockedUser?['username']?.toString() ?? '';
                  final fullImage =
                  blockedUser?['full_image']?.toString();

                  final isUnblocking =
                  unblockingUserIds.contains(userId);

                  return ListTile(
                    leading: CircleAvatar(
                      radius: 24.r,
                      backgroundImage: (fullImage != null &&
                          fullImage.isNotEmpty)
                          ? NetworkImage(fullImage)
                          : AssetImage(Assets.images.dummyProfileImageLogo),
                      /*child: (fullImage == null || fullImage.isEmpty)
                          ? Text(
                        name.isNotEmpty ? name[0] : '?',
                      )
                          : null,*/
                    ),
                    title: Text(
                      name,
                      style: ContextExtension(context).textTheme.headlineMedium
                          ?.copyWith(fontSize: 18),
                    ),
                    subtitle: Text(
                      '@$username',
                      style: ContextExtension(context).textTheme.bodyMedium
                          ?.copyWith(fontSize: 14),
                    ),
                    trailing: GestureDetector(
                      onTap: isUnblocking
                          ? null
                          : () => _unblockUser(blockedItem),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 8.h,
                        ),
                        decoration: BoxDecoration(
                          color: context.colorScheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(16.r),
                        ),
                        child: isUnblocking
                            ? SizedBox(
                          width: 18.w,
                          height: 18.w,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                            : shaderMask(
                          child: Text(
                            "Unblock",
                            style: ContextExtension(context).textTheme.bodyMedium,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          )
        ],
      ),
    );
  }
}