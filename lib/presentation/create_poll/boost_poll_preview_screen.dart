import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/presentation/create_poll/widgets/create_poll_dynamic_card.dart';
import 'package:davebarzz/presentation/create_poll/widgets/interactive_create_poll_dynamic_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import 'boost_poll_screen.dart';
import 'controller/create_poll_controller.dart';

class BoostPollPreviewScreen extends StatefulWidget {
  final bool showBoostSheetInitially;

  const BoostPollPreviewScreen({
    super.key,
    this.showBoostSheetInitially = true,
  });

  @override
  State<BoostPollPreviewScreen> createState() => _BoostPollPreviewScreenState();
}

class _BoostPollPreviewScreenState extends State<BoostPollPreviewScreen> {
  late final CreatePollController controller;
  bool _bottomSheetShown = false;

  @override
  void initState() {
    super.initState();
    controller = Get.find<CreatePollController>();

    if (widget.showBoostSheetInitially) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showBoostBottomSheet();
      });
    }
  }

  Future<void> _showBoostBottomSheet() async {
    if (_bottomSheetShown) return;
    _bottomSheetShown = true;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(
        ContextExtension(context).isDarkMode ? 0.58 : 0.38,
      ),
      builder: (context) => const _BoostPollBottomSheet(),
    );

    _bottomSheetShown = false;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return GetBuilder<CreatePollController>(
      builder: (pollController) {
        final item = pollController.buildDynamicPollFeedItem();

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
              item.userName,
              style: TextStyle(
                fontSize: 22.sp,
                fontWeight: FontWeight.w500,
                color: isDark ? appDarkTextPrimary : appLightTextPrimary,
              ),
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
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(18.w, 18.h, 18.w, 24.h),
              child: InteractiveCreatePollDynamicCard(
                item: item,
                showInsightAndBoostRow: true,
                showActions: true,
                onPollChanged: () {
                  pollController.update();
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BoostPollBottomSheet extends StatelessWidget {
  const _BoostPollBottomSheet();

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 20.h),
      decoration: BoxDecoration(
        color: isDark ? appDarkBackground : appLightBackground,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(26.r),
          topRight: Radius.circular(26.r),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 58.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: isDark ? Colors.white : const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(10.r),
              ),
            ),
            verticalSpace(22),
            Text(
              'Increase your reach',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 20.sp,
                fontWeight: FontWeight.w700,
                color: isDark ? appDarkTextPrimary : appLightTextPrimary,
              ),
            ),
            verticalSpace(12),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 10.w),
              child: Text(
                'Boosted polls appear higher in feeds and reach more users. You can boost it now, or go to your post later and boost it then.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15.sp,
                  height: 1.45,
                  fontWeight: FontWeight.w400,
                  color: isDark ? appDarkTextSecondary : appLightTextSecondary,
                ),
              ),
            ),
            verticalSpace(22),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: context.screenPop,
                    child: Container(
                      height: 44.h,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isDark ? appDarkCardBG : const Color(0xFFF3F4F6),
                        borderRadius: BorderRadius.circular(8.r),
                      ),
                      child: Text(
                        'Not Now',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w500,
                          color: isDark
                              ? appDarkTextPrimary
                              : appLightTextPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
                horizontalSpace(10),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      context.screenPush(const BoostPollScreen());
                    },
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
                        'Boost Poll',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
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
  }
}