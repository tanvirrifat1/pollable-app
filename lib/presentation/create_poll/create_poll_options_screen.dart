import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/presentation/create_poll/create_image_per_option_poll_screen.dart';
import 'package:davebarzz/presentation/create_poll/create_single_image_poll_screen.dart';
import 'package:davebarzz/presentation/create_poll/create_text_only_poll_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';

import 'all_draft_polls_screen.dart';
import 'binding/create_poll_binding.dart';
import 'controller/create_poll_controller.dart';

class CreatePollOptionsScreen extends StatelessWidget {
  const CreatePollOptionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return Scaffold(
      backgroundColor: isDark ? appDarkBackground : appLightBackground,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(20.w, 26.h, 20.w, 20.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              verticalSpace(18),
              Text(
                'Choose your poll format',
                style: TextStyle(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w500,
                  color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                ),
              ),
              verticalSpace(28),
              Expanded(
                child: GridView.count(
                  physics: const BouncingScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 16.w,
                  mainAxisSpacing: 16.h,
                  childAspectRatio: 0.92,
                  children: [
                    _PollFormatCard(
                      title: 'Only Text Poll',
                      imagePath: 'images/polls/text_only_poll.png',
                      onTap: () {
                        CreatePollBinding().dependencies();
                        final controller = Get.find<CreatePollController>();
                        controller.resetState();
                        context.screenPush(const CreateTextOnlyPollScreen());
                      },
                    ),
                    _PollFormatCard(
                      title: 'Single Image Poll',
                      imagePath:
                      'images/polls/single_image_poll.png',
                      onTap: () {
                        CreatePollBinding().dependencies();
                        final controller = Get.find<CreatePollController>();
                        controller.resetState();
                        context.screenPush(const CreateSingleImagePollScreen());
                      },
                    ),
                    _PollFormatCard(
                      title: 'Image Per Option',
                      imagePath:
                      'images/polls/image_per_option_poll.png',
                      onTap: () {
                        CreatePollBinding().dependencies();
                        final controller = Get.find<CreatePollController>();
                        controller.resetState();
                        context.screenPush(
                          const CreateImagePerOptionPollScreen(),
                        );
                      },
                    ),
                    _DraftPollCard(
                      onTap: () {
                        CreatePollBinding().dependencies();
                        context.screenPush(const AllDraftPollsScreen());
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PollFormatCard extends StatelessWidget {
  final String title;
  final String imagePath;
  final VoidCallback onTap;

  const _PollFormatCard({
    required this.title,
    required this.imagePath,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? appDarkCardBG : appLightCardBG,
          borderRadius: BorderRadius.circular(10.r),
        ),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Image.asset(
                  imagePath,
                  scale: 4,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            verticalSpace(8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w700,
                color: isDark ? appDarkTextPrimary : appLightTextPrimary,
              ),
            ),
            verticalSpace(6),
          ],
        ),
      ),
    );
  }
}

class _DraftPollCard extends StatelessWidget {
  final VoidCallback onTap;

  const _DraftPollCard({
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? appDarkCardBG : appLightCardBG,
          borderRadius: BorderRadius.circular(10.r),
        ),
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              'images/polls/all_draft_polls.svg',
            ),
            verticalSpace(16),
            Text(
              'All Draft Polls',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.sp,
                fontWeight: FontWeight.w700,
                color: isDark ? appDarkTextPrimary : appLightTextPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}