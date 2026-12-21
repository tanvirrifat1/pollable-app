import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class PollViewersBottomSheet extends StatefulWidget {
  final String selectedValue;

  const PollViewersBottomSheet({
    super.key,
    required this.selectedValue,
  });

  @override
  State<PollViewersBottomSheet> createState() =>
      _PollViewersBottomSheetState();
}

class _PollViewersBottomSheetState extends State<PollViewersBottomSheet> {
  late String selected;

  final List<String> options = const [
    'Everyone',
    'Only Following',
    'Link Only',
    'Only me',
  ];

  @override
  void initState() {
    super.initState();
    selected = widget.selectedValue;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? appDarkCardBG : appLightBackground,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(28.r),
          topRight: Radius.circular(28.r),
        ),
      ),
      padding: EdgeInsets.fromLTRB(18.w, 12.h, 18.w, 26.h),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: isDark
                    ? appDarkTextPrimary
                    : const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
            verticalSpace(20),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Show poll to',
                style: TextStyle(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w500,
                  color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                ),
              ),
            ),
            verticalSpace(10),
            ...options.map(
                  (option) => _ViewerOptionTile(
                title: option,
                isSelected: selected == option,
                onTap: () {
                  setState(() {
                    selected = option;
                  });
                  Navigator.pop(context, option);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ViewerOptionTile extends StatelessWidget {
  final String title;
  final bool isSelected;
  final VoidCallback onTap;

  const _ViewerOptionTile({
    required this.title,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 16.h),
        child: Row(
          children: [
            _SelectionBox(isSelected: isSelected),
            horizontalSpace(16),
            Text(
              title,
              style: TextStyle(
                fontSize: 17.sp,
                fontWeight: FontWeight.w400,
                color: isDark ? appDarkTextPrimary : appLightTextPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectionBox extends StatelessWidget {
  final bool isSelected;

  const _SelectionBox({
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return Container(
      width: 18.w,
      height: 18.w,
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFF7D66FF) : Colors.transparent,
        borderRadius: BorderRadius.circular(2.r),
        border: Border.all(
          color: isSelected
              ? const Color(0xFF7D66FF)
              : (isDark ? appDarkTextSecondary : appLightTextSecondary),
          width: 1.5.w,
        ),
      ),
      child: isSelected
          ? Icon(
        Icons.check,
        size: 12.sp,
        color: Colors.white,
      )
          : null,
    );
  }
}