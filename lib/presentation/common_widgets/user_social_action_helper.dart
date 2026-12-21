import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../config/colors.dart';
import '../../config/context_extension.dart';
import '../../domain/usecases/other_profile/get_other_user_profile_usecase.dart';
import '../../domain/usecases/social/follow_user_usecase.dart';
import '../../domain/usecases/social/unfollow_user_usecase.dart';
import '../common_widgets/binding/social_follow_binding.dart';
import '../common_widgets/bottom_nav_controller.dart';
import '../home/binding/other_profile_binding.dart';
import '../home/other_profile_view.dart';
import '../message_screen/bindings/message_binding.dart';
import '../message_screen/controller/message_controller.dart';
import '../profile_section/controller/profile_controller.dart';

Widget premiumVerifiedIcon({double? size}) {
  return Icon(
    Icons.verified_rounded,
    size: size ?? 16.r,
    color: gradientBlue,
  );
}

int _toInt(dynamic value) {
  if (value is int) return value;
  if (value is double) return value.toInt();
  if (value is String) return int.tryParse(value) ?? 0;
  return 0;
}

bool isCurrentUser(int userId) {
  if (!Get.isRegistered<ProfileController>()) return false;

  final currentUserId = _toInt(Get.find<ProfileController>().profile.value?.id);
  return currentUserId != 0 && currentUserId == userId;
}

void openSmartUserProfile(
    BuildContext context, {
      required int userId,
      required String name,
      required String username,
      required String imageUrl,
    }) {
  if (userId == 0) return;

  if (isCurrentUser(userId)) {
    if (Get.isRegistered<BottomNavController>()) {
      Get.find<BottomNavController>().changeIndex(4);
    }
    Navigator.of(context).maybePop();
    return;
  }

  OtherProfileBinding().dependencies();

  final handle = username.trim().isEmpty
      ? ''
      : username.trim().startsWith('@')
      ? username.trim()
      : '@${username.trim()}';

  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => OtherProfileView(
        userId: userId,
        userName: name.trim().isNotEmpty ? name.trim() : username.trim(),
        userHandle: handle,
        profileImageUrl: imageUrl,
      ),
    ),
  );
}

Future<bool> toggleFollowUserByState({
  required int userId,
}) async {
  if (userId == 0 || isCurrentUser(userId)) return false;

  SocialFollowBinding().dependencies();
  OtherProfileBinding().dependencies(); // registers GetOtherUserProfileUsecase

  final getOtherUserProfileUsecase = Get.find<GetOtherUserProfileUsecase>();
  final followUserUseCase = Get.find<FollowUserUseCase>();
  final unfollowUserUseCase = Get.find<UnfollowUserUseCase>();

  final profile = await getOtherUserProfileUsecase(userId: userId);

  if (profile.isFollowing) {
    await unfollowUserUseCase(userId: userId);
    return false;
  }

  await followUserUseCase(userId: userId);
  return true;
}

Future<bool> isUserFollowedByMe(int userId) async {
  if (userId == 0 || isCurrentUser(userId)) return false;

  SocialFollowBinding().dependencies();
  OtherProfileBinding().dependencies(); // registers GetOtherUserProfileUsecase

  final profile = await Get.find<GetOtherUserProfileUsecase>()(
    userId: userId,
  );

  return profile.isFollowing;
}

Future<bool> toggleBlockUser({
  required int userId,
}) async {
  if (userId == 0 || isCurrentUser(userId)) return false;

  MessageBinding().dependencies();

  final messageController = Get.find<MessageController>();

  // Fresh block list first, so we don't block someone who is already blocked.
  await messageController.loadBlockedUsers();
  return await messageController.toggleBlockForUser(userId);
}

bool isUserBlocked(int userId) {
  if (!Get.isRegistered<MessageController>()) return false;
  return Get.find<MessageController>().blockedUserIds.contains(userId);
}

class VerifiedNameRow extends StatelessWidget {
  final String name;
  final bool isPremium;
  final TextStyle? style;
  final int maxLines;

  const VerifiedNameRow({
    super.key,
    required this.name,
    required this.isPremium,
    this.style,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            name,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        if (isPremium) ...[
          SizedBox(width: 4.w),
          premiumVerifiedIcon(size: 15.r),
        ],
      ],
    );
  }
}

class FollowIconButton extends StatefulWidget {
  final int userId;
  final bool initialFollowing;
  final ValueChanged<bool>? onChanged;

  const FollowIconButton({
    super.key,
    required this.userId,
    this.initialFollowing = false,
    this.onChanged,
  });

  @override
  State<FollowIconButton> createState() => _FollowIconButtonState();
}

class _FollowIconButtonState extends State<FollowIconButton> {
  late bool _isFollowing;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _isFollowing = widget.initialFollowing;
    _loadState();
  }

  Future<void> _loadState() async {
    if (widget.userId == 0 || isCurrentUser(widget.userId)) return;

    try {
      final followed = await isUserFollowedByMe(widget.userId);
      if (!mounted) return;
      setState(() => _isFollowing = followed);
      widget.onChanged?.call(followed);
    } catch (_) {}
  }

  Future<void> _toggle() async {
    if (_isLoading) return;
    if (widget.userId == 0 || isCurrentUser(widget.userId)) return;

    setState(() => _isLoading = true);

    try {
      final followed = await toggleFollowUserByState(userId: widget.userId);
      if (!mounted) return;

      setState(() => _isFollowing = followed);
      widget.onChanged?.call(followed);
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to update follow status'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // userId 0 = anonymous voter/commenter: nothing to follow.
    if (widget.userId == 0 || isCurrentUser(widget.userId)) {
      return const SizedBox.shrink();
    }

    return GestureDetector(
      onTap: _toggle,
      child: _isLoading
          ? SizedBox(
        width: 18.r,
        height: 18.r,
        child: const CircularProgressIndicator(strokeWidth: 2),
      )
          : Icon(
        _isFollowing
            ? Icons.person_remove_alt_1_outlined
            : Icons.person_add_alt_1_outlined,
        size: 22.r,
        color: context.colorScheme.onSurface,
      ),
    );
  }
}

class UserActionMoreButton extends StatefulWidget {
  final int userId;
  final String name;
  final String username;
  final String imageUrl;
  final bool initialFollowing;
  final ValueChanged<bool>? onFollowChanged;

  const UserActionMoreButton({
    super.key,
    required this.userId,
    required this.name,
    required this.username,
    required this.imageUrl,
    this.initialFollowing = false,
    this.onFollowChanged,
  });

  @override
  State<UserActionMoreButton> createState() => _UserActionMoreButtonState();
}

class _UserActionMoreButtonState extends State<UserActionMoreButton> {
  bool _isFollowing = false;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _isFollowing = widget.initialFollowing;
    _loadState();
  }

  Future<void> _loadState() async {
    if (widget.userId == 0 || isCurrentUser(widget.userId)) return;

    try {
      final followed = await isUserFollowedByMe(widget.userId);
      if (!mounted) return;
      setState(() => _isFollowing = followed);
    } catch (_) {}
  }

  Future<void> _onMenuSelected(int value) async {
    if (_isLoading) return;

    if (value == 0) {
      openSmartUserProfile(
        context,
        userId: widget.userId,
        name: widget.name,
        username: widget.username,
        imageUrl: widget.imageUrl,
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (value == 1) {
        final followed = await toggleFollowUserByState(userId: widget.userId);

        if (!mounted) return;

        setState(() => _isFollowing = followed);
        widget.onFollowChanged?.call(followed);
      }

      if (value == 2) {
        await toggleBlockUser(userId: widget.userId);
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to update user action'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.userId == 0 || isCurrentUser(widget.userId)) {
      return const SizedBox.shrink();
    }

    final blocked = isUserBlocked(widget.userId);

    return PopupMenuButton<int>(
      icon: Icon(
        Icons.more_vert,
        size: 22.r,
        color: context.colorScheme.onSurface,
      ),
      color: context.colorScheme.secondaryContainer,
      offset: const Offset(0, 35),
      onSelected: _onMenuSelected,
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 0,
          child: Text(
            'View Profile',
            style: context.bodyMedium,
          ),
        ),
        PopupMenuItem(
          value: 1,
          child: Text(
            _isLoading
                ? 'Please wait...'
                : _isFollowing
                ? 'Unfollow'
                : 'Follow',
            style: context.bodyMedium,
          ),
        ),
        PopupMenuItem(
          value: 2,
          child: Text(
            blocked ? 'Unblock' : 'Block',
            style: context.bodyMedium?.copyWith(
              color: Colors.red,
            ),
          ),
        ),
      ],
    );
  }
}