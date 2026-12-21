import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/presentation/sign_in/sign_in.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';

import '../../gen/assets.gen.dart';
import '../common_widgets/bottom_nav_shell.dart';
import 'controller/onboarding_controller.dart';

class NotificationPermissionScreen extends StatefulWidget {
  const NotificationPermissionScreen({super.key});

  @override
  State<NotificationPermissionScreen> createState() => _NotificationPermissionScreenState();
}

class _NotificationPermissionScreenState extends State<NotificationPermissionScreen> {
  late final OnboardingController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<OnboardingController>();
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _submitOnboarding() async {
    final message = await controller.submitOnboarding(false);

    if (!mounted) return;

    if (message != null) {
      showMessage(message);
    }

    if (controller.submitSuccess.value) {
      context.screenPush(SignIn());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            children: [
              verticalSpace(context.deviceScreenHeight * 0.03),
              Image(image: AssetImage(Assets.images.notification.path)),
              verticalSpace(20),
              Text(
                "Stay Updated",
                textAlign: TextAlign.center,
                style: context.textTheme.headlineLarge,
              ),
              const SizedBox(height: 8),
              Text(
                textAlign: TextAlign.center,
                "Get notified when people vote on your polls, comment, or when new polls match your interests",
                style: context.textTheme.bodySmall,
              ),
              verticalSpace(20),
              Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: appBlue200
                ),
                child: Row(
                  children: [
                    Container(
                      width: 6.w,
                      height: 40.h,
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                        gradient: LinearGradient(colors: [gradientBlue, gradientPurple])
                      ),
                    ),
                    horizontalSpace(10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("New votes on your polls", style: context.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700
                        ),),
                        Text("See who is engaging with your content"
                        , style: context.textTheme.bodySmall,),
                      ],
                    )
                  ],
                ),
              ),
              verticalSpace(10),
              Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: appBlue200
                ),
                child: Row(
                  children: [
                    Container(
                      width: 6.w,
                      height: 40.h,
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                        gradient: LinearGradient(colors: [gradientBlue, gradientPurple])
                      ),
                    ),
                    horizontalSpace(10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Comments and replies", style: context.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w700
                        ),),
                        Text("Join the conversation in real-time"
                        , style: context.textTheme.bodySmall,),
                      ],
                    )
                  ],
                ),
              ),
              verticalSpace(10),
              Container(
                padding: EdgeInsets.all(10),
                decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color: appBlue200
                ),
                child: Row(
                  children: [
                    Container(
                      width: 6.w,
                      height: 40.h,
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          gradient: LinearGradient(colors: [gradientBlue, gradientPurple])
                      ),
                    ),
                    horizontalSpace(10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Poll of the day", style: context.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700
                        ),),
                        Text("Never miss trending polls"
                          , style: context.textTheme.bodySmall,),
                      ],
                    )
                  ],
                ),
              ),
              Spacer(),
              // Bottom buttons
              Column(
                children: [
                  Obx(
                        () => Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        gradient: const LinearGradient(
                          colors: [gradientBlue, gradientPurple],
                        ),
                      ),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: controller.isSubmitting.value ? null : _submitOnboarding,
                        child: controller.isSubmitting.value
                            ? SizedBox(
                          width: 22.w,
                          height: 22.h,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                            : const Text(
                          "Continue",
                          style: TextStyle(fontSize: 18, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: controller.isSubmitting.value ? null : _submitOnboarding,
                    child: ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (Rect bounds) {
                        return LinearGradient(
                          colors: [gradientBlue, gradientPurple],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ).createShader(bounds);
                      },
                      child: Text('Maybe Later', style: context.textTheme.bodyMedium),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
