import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/presentation/common_widgets/common_widgets.dart';
import 'package:davebarzz/presentation/create_poll/poll_viewers_bottom_sheet.dart';
import 'package:davebarzz/presentation/create_poll/tag_people_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../common_widgets/bottom_nav_controller.dart';
import '../common_widgets/bottom_nav_shell.dart';
import '../common_widgets/poll_sync_controller.dart';
import 'all_draft_polls_screen.dart';
import 'boost_poll_preview_screen.dart';
import 'controller/create_poll_controller.dart';

class PollSettingsScreen extends StatefulWidget {
  const PollSettingsScreen({super.key});

  @override
  State<PollSettingsScreen> createState() => _PollSettingsScreenState();
}

class _PollSettingsScreenState extends State<PollSettingsScreen> {
  late final CreatePollController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<CreatePollController>();
  }

  Future<void> _openViewersSheet() async {
    final value = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => PollViewersBottomSheet(
        selectedValue: controller.privacyUiValue,
      ),
    );

    if (value != null) {
      controller.setPrivacyFromUi(value);
    }
  }

  Future<void> _handleSaveDraft() async {
    final ok = await controller.saveDraft();
    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(controller.submitError),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Draft saved successfully'),
      ),
    );

    controller.resetState();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const BottomNavShell(),
      ),
          (route) => false,
    );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const AllDraftPollsScreen(),
      ),
    );
  }

  Future<void> _handlePublish() async {
    final ok = await controller.publishPoll();
    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(controller.submitError)),
      );
      return;
    }

    if (controller.isEditMode && controller.isEditingDraft) {
      controller.resetState();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const BottomNavShell()),
            (route) => false,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Poll published successfully')),
      );
      return;
    }

    if (controller.isEditMode) {
      final updatedItem = controller.buildDynamicPollFeedItem();

      try {
        Get.find<PollSyncController>().updatePoll(updatedItem);
      } catch (_) {}

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const BottomNavShell(),
        ),
            (route) => false,
      );

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Poll updated successfully')),
      );
      return;
    }

    controller.resetState();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const BottomNavShell()),
          (route) => false,
    );

    context.screenPush(
      const BoostPollPreviewScreen(
        showBoostSheetInitially: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return GetBuilder<CreatePollController>(
      builder: (pollController) {
        return Scaffold(
          backgroundColor: isDark ? appDarkBackground : appLightBackground,
          appBar: AppBar(
            backgroundColor: isDark ? appDarkBackground : appLightBackground,
            elevation: 0,
            scrolledUnderElevation: 0,
            centerTitle: true,
            leading: IconButton(
              onPressed: context.screenPop,
              icon: Icon(
                Icons.arrow_back_ios_new,
                size: 20.sp,
                color: isDark ? appDarkTextPrimary : appLightTextPrimary,
              ),
            ),
            title: Text(
              'Create Poll',
              style: ContextExtension(context).textTheme.headlineMedium,
            ),
            bottom: PreferredSize(
              preferredSize: Size.fromHeight(1.h),
              child: Container(
                height: 1.h,
                color: isDark ? appDarkBorder : appLightBorder,
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(18.w, 20.h, 18.w, 26.h),
              child: Column(
                children: [
                  _SettingsRow(
                    title: 'Who can see this poll?',
                    value: pollController.privacyUiValue,
                    onTap: _openViewersSheet,
                  ),
                  _SettingsRow(
                    title: 'Tag People',
                    value: pollController.selectedUsers.isEmpty
                        ? null
                        : '${pollController.selectedUsers.length} selected',
                    onTap: () async {
                      final result = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const TagPeopleScreen(),
                        ),
                      );

                      if (result == true && mounted) {
                        setState(() {});
                      }
                    },
                  ),
                  _CommentSwitchRow(
                    value: pollController.allowComments,
                    onChanged: pollController.setAllowComments,
                  ),
                  _AnonymousSwitchRow(
                    value: pollController.isAnonymous,
                    onChanged: pollController.setAnonymous,
                  ),
                  const Spacer(),
                  if (pollController.isSubmitting)
                    Padding(
                      padding: EdgeInsets.only(bottom: 12.h),
                      child: const CircularProgressIndicator(),
                    ),
                  Row(
                    children: [
                      if (!pollController.isEditMode ||
                          pollController.isEditingDraft) ...[
                        Expanded(
                          child: _DraftButton(
                            onTap: pollController.isSubmitting
                                ? () {}
                                : _handleSaveDraft,
                          ),
                        ),
                        horizontalSpace(14),
                      ],
                      Expanded(
                        child: _PublishButton(
                          text: pollController.isEditMode &&
                                  !pollController.isEditingDraft
                              ? 'Edit'
                              : 'Publish',
                          onTap: pollController.isSubmitting
                              ? () {}
                              : _handlePublish,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SettingsRow extends StatelessWidget {
  final String title;
  final String? value;
  final VoidCallback onTap;

  const _SettingsRow({
    required this.title,
    required this.onTap,
    this.value,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 18.h),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isDark ? appDarkBorder : appLightBorder,
              width: 1.w,
            ),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16.sp,
                  fontWeight: FontWeight.w400,
                  color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                ),
              ),
            ),
            if (value != null)
              Padding(
                padding: EdgeInsets.only(right: 10.w),
                child: Text(
                  value!,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w700,
                    color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                  ),
                ),
              ),
            Icon(
              Icons.arrow_forward_ios,
              size: 18.sp,
              color: isDark ? appDarkTextPrimary : appLightTextPrimary,
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentSwitchRow extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _CommentSwitchRow({
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return Container(
      padding: EdgeInsets.symmetric(vertical: 18.h),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Allow comments',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w400,
                color: isDark ? appDarkTextPrimary : appLightTextPrimary,
              ),
            ),
          ),
          _CustomCommentSwitch(
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _CustomCommentSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _CustomCommentSwitch({
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeInOut,
        width: 38.w,
        height: 22.h,
        padding: EdgeInsets.symmetric(horizontal: 2.5.w),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30.r),
          gradient: value
              ? const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              gradientBlue,
              gradientPurple,
            ],
          )
              : null,
          color: value
              ? null
              : (isDark
              ? const Color(0xFF94A3B8)
              : const Color(0xFF64748B)),
          boxShadow: value
              ? [
            BoxShadow(
              color: gradientPurple.withOpacity(0.18),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ]
              : null,
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            width: 17.w,
            height: 17.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.10),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnonymousSwitchRow extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;

  const _AnonymousSwitchRow({
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return Container(
      padding: EdgeInsets.symmetric(vertical: 18.h),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Anonymous poll',
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w400,
                color: isDark ? appDarkTextPrimary : appLightTextPrimary,
              ),
            ),
          ),
          _CustomCommentSwitch( // reuse same switch UI
            value: value,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _DraftButton extends StatelessWidget {
  final VoidCallback onTap;

  const _DraftButton({
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44.h,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isDark ? appDarkCardBG : const Color(0xFFEAF0FA),
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: shaderMask(
          child: Text(
            'Save as Draft',
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

class _PublishButton extends StatelessWidget {
  final VoidCallback onTap;
  final String text;

  const _PublishButton({
    required this.onTap,
    this.text = 'Publish',
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44.h,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [gradientBlue, gradientPurple],
          ),
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}