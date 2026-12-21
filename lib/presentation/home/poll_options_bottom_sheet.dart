import 'package:davebarzz/config/context_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:fluttericon/octicons_icons.dart';

import '../../config/colors.dart';
import '../../services/poll_actions_api.dart';
import 'home.dart';

Future<void> showPollOptionsBottomSheet(
    BuildContext context, {
      required PollFeedItem item,
      required ValueChanged<bool> onAnonymousVoteChanged,
      required VoidCallback onBookmarkTap,
      required ValueChanged<String> onReportTap,
      required VoidCallback onShareTap,
      VoidCallback? onEditPollTap,
      VoidCallback? onDeletePollTap,
    }) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: false,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withOpacity(0.55),
    builder: (_) => PollOptionsBottomSheet(
      parentContext: context,
      item: item,
      onAnonymousVoteChanged: onAnonymousVoteChanged,
      onBookmarkTap: onBookmarkTap,
      onReportTap: onReportTap,
      onShareTap: onShareTap,
      onEditPollTap: onEditPollTap,
      onDeletePollTap: onDeletePollTap,
    ),
  );
}

Future<void> showEditPollDisclaimerDialog(
    BuildContext context, {
      required VoidCallback onConfirm,
    }) async {
  await showDialog(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) {
      final colorScheme = context.colorScheme;
      final textTheme = ContextExtension(context).textTheme;

      final bool isDark = Theme.of(context).brightness == Brightness.dark;

      final Color dialogColor = colorScheme.secondaryContainer;
      final Color primaryTextColor = colorScheme.onSurface;
      final Color secondaryTextColor = colorScheme.onSurface.withOpacity(0.78);

      final Color warningCircleColor =
      isDark ? const Color(0xFF3A2614) : const Color(0xFFFFE9CC);

      final Color dangerBoxColor =
      isDark ? const Color(0xFF2A1113) : const Color(0xFFFFF1F1);

      final Color dangerBorderColor =
      isDark ? const Color(0xFF7F1D1D) : const Color(0xFFF4CACA);

      final Color dangerTextColor =
      isDark ? const Color(0xFFFF6B6B) : const Color(0xFFD92D20);

      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.symmetric(horizontal: 20.w),
        child: Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(22.w, 22.h, 22.w, 18.h),
          decoration: BoxDecoration(
            color: dialogColor,
            borderRadius: BorderRadius.circular(20.r),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.45 : 0.18),
                blurRadius: 22,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56.w,
                height: 56.w,
                decoration: BoxDecoration(
                  color: warningCircleColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.warning_amber_rounded,
                  color: const Color(0xFFFF8A00),
                  size: 30.sp,
                ),
              ),
              SizedBox(height: 18.h),
              Text(
                'Important Disclaimer',
                textAlign: TextAlign.center,
                style: textTheme.titleLarge?.copyWith(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w700,
                  color: primaryTextColor,
                ),
              ),
              SizedBox(height: 18.h),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'You are about to edit a poll that has already been published.',
                  textAlign: TextAlign.left,
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 14.sp,
                    height: 1.5,
                    color: secondaryTextColor,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
              SizedBox(height: 12.h),
              RichText(
                text: TextSpan(
                  style: textTheme.bodyMedium?.copyWith(
                    fontSize: 14.sp,
                    height: 1.6,
                    color: secondaryTextColor,
                    fontWeight: FontWeight.w400,
                  ),
                  children: [
                    TextSpan(
                      text: 'Why this matters: ',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: primaryTextColor,
                      ),
                    ),
                    const TextSpan(
                      text:
                      'People may have already voted, reacted, and commented on this poll. Changing the question, images, or options modifies the original context, which can be misleading or unethical for users who have already cast their votes.',
                    ),
                  ],
                ),
              ),
              SizedBox(height: 16.h),
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                decoration: BoxDecoration(
                  color: dangerBoxColor,
                  borderRadius: BorderRadius.circular(10.r),
                  border: Border.all(
                    color: dangerBorderColor,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Consequences of Editing:',
                      style: textTheme.bodyMedium?.copyWith(
                        fontSize: 13.5.sp,
                        fontWeight: FontWeight.w700,
                        color: dangerTextColor,
                      ),
                    ),
                    SizedBox(height: 8.h),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(top: 3.h),
                          child: Text(
                            '•',
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.w700,
                              color: dangerTextColor,
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: Text(
                            'All existing votes and reactions will be reset/removed.',
                            style: textTheme.bodyMedium?.copyWith(
                              fontSize: 13.5.sp,
                              height: 1.5,
                              fontWeight: FontWeight.w500,
                              color: dangerTextColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: 22.h),
              Row(
                children: [
                  Expanded(
                    child: _DisclaimerActionButton(
                      text: 'Cancel',
                      onTap: () {
                        Navigator.of(dialogContext).pop();
                      },
                    ),
                  ),
                  SizedBox(width: 12.w),
                  Expanded(
                    child: _DisclaimerActionButton(
                      text: 'I Understand,\nEdit Poll',
                      onTap: () {
                        Navigator.of(dialogContext).pop();
                        onConfirm();
                      },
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
}

const List<String> pollReportReasons = [
  'Spam',
  'Harassment or hate speech',
  'Violence or dangerous content',
  'Nudity or sexual content',
  'False information',
  'Something else',
];

/// Asks why the poll is being reported; returns null if cancelled.
Future<String?> showPollReportReasonDialog(BuildContext context) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => SimpleDialog(
      backgroundColor: context.colorScheme.secondaryContainer,
      title: Text(
        'Why are you reporting this poll?',
        style: ContextExtension(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: context.colorScheme.onSurface,
        ),
      ),
      children: [
        for (final reason in pollReportReasons)
          SimpleDialogOption(
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 12.h),
            onPressed: () => Navigator.of(dialogContext).pop(reason),
            child: Text(
              reason,
              style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                color: context.colorScheme.onSurface,
              ),
            ),
          ),
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: EdgeInsets.only(right: 12.w),
            child: TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
          ),
        ),
      ],
    ),
  );
}

class PollOptionsBottomSheet extends StatefulWidget {
  final BuildContext parentContext;
  final PollFeedItem item;
  final ValueChanged<bool> onAnonymousVoteChanged;
  final VoidCallback onBookmarkTap;
  final ValueChanged<String> onReportTap;
  final VoidCallback onShareTap;
  final VoidCallback? onEditPollTap;
  final VoidCallback? onDeletePollTap;

  const PollOptionsBottomSheet({
    super.key,
    required this.parentContext,
    required this.item,
    required this.onAnonymousVoteChanged,
    required this.onBookmarkTap,
    required this.onReportTap,
    required this.onShareTap,
    this.onEditPollTap,
    this.onDeletePollTap,
  });

  @override
  State<PollOptionsBottomSheet> createState() => _PollOptionsBottomSheetState();
}

class _PollOptionsBottomSheetState extends State<PollOptionsBottomSheet> {
  late bool _anonymousVoteValue;
  bool _savingAnonymous = false;

  Future<void> _onAnonymousChanged(bool value) async {
    if (_savingAnonymous) return;

    // Before voting the switch only decides how the vote will be cast.
    // After voting it changes the existing vote on the server.
    if (widget.item.isVoted) {
      setState(() {
        _anonymousVoteValue = value;
        _savingAnonymous = true;
      });
      final ok = await PollActionsApi.setVoteAnonymous(
        pollId: widget.item.id,
        isAnonymous: value,
      );
      if (!mounted) return;
      setState(() {
        _savingAnonymous = false;
        if (!ok) _anonymousVoteValue = !value;
      });
      if (!ok) return;
    } else {
      setState(() {
        _anonymousVoteValue = value;
      });
    }

    widget.onAnonymousVoteChanged(value);
  }

  @override
  void initState() {
    super.initState();
    _anonymousVoteValue = widget.item.voteAnonymously;
  }

  @override
  Widget build(BuildContext context) {
    final sheetColor = context.colorScheme.secondaryContainer;

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: sheetColor,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24.r),
            topRight: Radius.circular(24.r),
          ),
        ),
        padding: EdgeInsets.only(
          top: 12.h,
          bottom: 18.h,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: context.colorScheme.onSurface.withAlpha(220),
                borderRadius: BorderRadius.circular(33554400.r),
              ),
            ),
            SizedBox(height: 12.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const _SheetItem(
                  icon: Octicons.gist_secret,
                  title: "Vote Anonymously",
                ),
                Padding(
                  padding: EdgeInsets.only(right: 10.w),
                  child: Switch(
                    thumbIcon: WidgetStateProperty.all(
                      const Icon(Icons.circle, color: Colors.white),
                    ),
                    activeTrackColor: gradientBlue,
                    trackOutlineColor:
                    WidgetStateProperty.all(Colors.transparent),
                    value: _anonymousVoteValue,
                    onChanged: _savingAnonymous ? null : _onAnonymousChanged,
                  ),
                ),
              ],
            ),
            _SheetItem(
              icon: Icons.share_outlined,
              title: "Share",
              onTap: () async {
                Navigator.pop(context);
                widget.onShareTap();
              },
            ),
            _SheetItem(
              icon: widget.item.isBookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_border_rounded,
              title: widget.item.isBookmarked ? "Remove Bookmark" : "Bookmark",
              onTap: () {
                Navigator.pop(context);
                widget.onBookmarkTap();
              },
            ),
            _SheetItem(
              icon: Icons.flag_outlined,
              title: "Report",
              onTap: () {
                final parentContext = widget.parentContext;
                Navigator.pop(context);

                Future.delayed(const Duration(milliseconds: 150), () async {
                  if (!parentContext.mounted) return;
                  final reason = await showPollReportReasonDialog(parentContext);
                  if (reason == null) return;
                  widget.onReportTap(reason);
                });
              },
            ),
            if (widget.item.isMyPoll && widget.onEditPollTap != null)
              _SheetItem(
                icon: Icons.edit_outlined,
                title: "Edit Poll",
                onTap: () {
                  final parentContext = widget.parentContext;
                  Navigator.pop(context);

                  Future.delayed(const Duration(milliseconds: 150), () {
                    if (!parentContext.mounted) return;

                    showEditPollDisclaimerDialog(
                      parentContext,
                      onConfirm: widget.onEditPollTap!,
                    );
                  });
                },
              ),
            if (widget.item.isMyPoll && widget.onDeletePollTap != null)
              _SheetItem(
                icon: Icons.delete_outline,
                title: "Delete Poll",
                onTap: () {
                  final parentContext = widget.parentContext;
                  Navigator.pop(context);

                  Future.delayed(const Duration(milliseconds: 150), () async {
                    if (!parentContext.mounted) return;
                    final confirmed = await showDialog<bool>(
                      context: parentContext,
                      builder: (dialogContext) => AlertDialog(
                        title: const Text('Delete poll?'),
                        content: const Text(
                          'This poll and all its votes, reactions and comments will be deleted. This cannot be undone.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(false),
                            child: const Text('Cancel'),
                          ),
                          TextButton(
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(true),
                            child: const Text(
                              'Delete',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                    );
                    if (confirmed == true) widget.onDeletePollTap!();
                  });
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _SheetItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback? onTap;

  const _SheetItem({
    required this.icon,
    required this.title,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 28.w, vertical: 16.h),
        child: Row(
          children: [
            Icon(
              icon,
              size: 24.sp,
              color: context.colorScheme.onSurface,
            ),
            SizedBox(width: 16.w),
            Text(
              title,
              style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                height: 1.5,
                color: context.colorScheme.onSurface,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DisclaimerActionButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const _DisclaimerActionButton({
    required this.text,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10.r),
        onTap: onTap,
        child: Ink(
          height: 56.h,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10.r),
            gradient: const LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Color(0xFF4F86F7),
                Color(0xFF6C2CF3),
              ],
            ),
          ),
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  height: 1.25,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}