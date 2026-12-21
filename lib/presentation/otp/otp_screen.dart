import 'package:davebarzz/services/app_snackbar.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../config/colors.dart';
import '../../config/utils.dart';
import '../../data/providers/auth_provider.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/usecases/resend_otp_usecase.dart';
import '../../domain/usecases/verify_account_otp_usecase.dart';
import '../../domain/usecases/verify_reset_otp_usecase.dart';
import '../../gen/assets.gen.dart';
import '../../services/secure_storage_service.dart';
import '../onboarding/info_screen.dart';
import '../password_screen/reset_password_screen.dart';
import 'controller/otp_verify_controller.dart';

enum OtpPurpose {
  signUp,
  resetPassword,
}

class OtpVerifyScreen extends StatefulWidget {
  final String phone;
  final OtpPurpose purpose;

  const OtpVerifyScreen({
    super.key,
    required this.phone,
    this.purpose = OtpPurpose.signUp,
  });

  @override
  State<OtpVerifyScreen> createState() => _OtpVerifyScreenState();
}

class _OtpVerifyScreenState extends State<OtpVerifyScreen> {
  late final OtpVerifyController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.put(
      OtpVerifyController(
        resendOtpUseCase: ResendOtpUseCase(
          repository: AuthRepositoryImpl(
            authProvider: AuthProvider(),
          ),
        ),
        verifyAccountOtpUseCase: VerifyAccountOtpUseCase(
          repository: AuthRepositoryImpl(
            authProvider: AuthProvider(),
          ),
        ),
        verifyResetOtpUseCase: VerifyResetOtpUseCase(
          repository: AuthRepositoryImpl(
            authProvider: AuthProvider(),
          ),
        ),
        secureStorageService: SecureStorageService(),
      ),
    );

    controller.initializePhone(widget.phone);
  }

  Future<void> _submitOtp() async {
    final message = widget.purpose == OtpPurpose.resetPassword
        ? await controller.verifyResetOtp()
        : await controller.verifyOtp();

    if (!mounted || message == null) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );

    if (controller.verifySuccess.value) {
      if (widget.purpose == OtpPurpose.resetPassword) {
        context.screenPush(
          ResetPasswordScreen(
            phone: widget.phone,
            resetSecret: controller.resetSecret.value,
          ),
        );
      } else {
        context.screenPush(const InfoScreen());
      }
    }
  }

  Future<void> _resendOtp() async {
    if (controller.secondsLeft.value > 0 || controller.isResending.value) return;

    final message = await controller.resendOtp();

    if (!mounted || message == null) return;

    AppSnackbar.show(
      'Info',
      message,
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Widget _buildOtpField(BuildContext context, int index) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: SizedBox(
        width: 40.w,
        height: 50.h,
        child: TextField(
          cursorColor: context.colorScheme.onSurface,
          controller: controller.otpControllers[index],
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          maxLength: 1,
          decoration: InputDecoration(
            counterText: "",
            border: OutlineInputBorder(
              borderSide: BorderSide(
                color: context.colorScheme.outline,
              ),
              borderRadius: BorderRadius.circular(10.r),
            ),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(
                color: context.colorScheme.outline,
              ),
              borderRadius: BorderRadius.circular(10.r),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(
                color: context.colorScheme.primary,
              ),
              borderRadius: BorderRadius.circular(10.r),
            ),
            filled: true,
            fillColor: context.colorScheme.primaryContainer,
          ),
          onChanged: (value) {
            if (value.isNotEmpty && index < 5) {
              FocusScope.of(context).nextFocus();
            } else if (value.isEmpty && index > 0) {
              FocusScope.of(context).previousFocus();
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.arrow_back_ios),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        Center(
                          child: Image.asset(Assets.images.logo.path),
                        ),
                        verticalSpace(20),
                        Text(
                          "OTP Verification",
                          style: ContextExtension(context).textTheme.headlineLarge,
                        ),
                        verticalSpace(20),
                        Text(
                          "Enter the otp sent to -",
                          style: ContextExtension(context).textTheme.bodyMedium,
                        ),
                        Text(
                          widget.phone,
                          style: ContextExtension(context).textTheme.labelMedium,
                        ),
                        verticalSpace(30),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                            6,
                                (index) => _buildOtpField(context, index),
                          ),
                        ),
                        verticalSpace(10),
                        Obx(
                              () => Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                controller.secondsLeft.value.toString(),
                                style: ContextExtension(context).textTheme.bodyMedium,
                              ),
                              SizedBox(width: 4.w),
                              Text(
                                "Sec",
                                style: ContextExtension(context).textTheme.labelMedium,
                              ),
                            ],
                          ),
                        ),
                        verticalSpace(10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Don't receive code?",
                              style: ContextExtension(context).textTheme.bodyMedium,
                            ),
                            Obx(
                                  () => TextButton(
                                onPressed: (controller.secondsLeft.value == 0 &&
                                    !controller.isResending.value)
                                    ? _resendOtp
                                    : null,
                                child: ShaderMask(
                                  blendMode: BlendMode.srcIn,
                                  shaderCallback: (Rect bounds) {
                                    return LinearGradient(
                                      colors: [gradientBlue, gradientPurple],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ).createShader(bounds);
                                  },
                                  child: Text(
                                    controller.isResending.value
                                        ? 'Sending...'
                                        : 'Re-send',
                                    style: ContextExtension(context).textTheme.bodyMedium,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        verticalSpace(10),
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10.r),
                            gradient: LinearGradient(
                              colors: [gradientBlue, gradientPurple],
                            ),
                          ),
                          child: Obx(
                                () => ElevatedButton(
                              onPressed: controller.isSubmitting.value
                                  ? null
                                  : _submitOtp,
                              child: controller.isSubmitting.value
                                  ? SizedBox(
                                width: 20.w,
                                height: 20.h,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                                  : const Text("Submit"),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
