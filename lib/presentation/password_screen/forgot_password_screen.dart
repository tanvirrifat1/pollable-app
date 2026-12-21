import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/presentation/password_screen/reset_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:get/get_navigation/src/extension_navigation.dart';
import 'package:get/get_navigation/src/snackbar/snackbar.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';

import '../../config/colors.dart';
import '../../config/utils.dart';
import '../../data/providers/auth_provider.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/usecases/request_password_reset_usecase.dart';
import '../../gen/assets.gen.dart';
import '../../main.dart';
import '../otp/otp_screen.dart';
import 'controller/forgot_password_controller.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  late final ForgotPasswordController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.put(
      ForgotPasswordController(
        requestPasswordResetUseCase: RequestPasswordResetUseCase(
          repository: AuthRepositoryImpl(
            authProvider: AuthProvider(),
          ),
        ),
      ),
    );
  }

  Future<void> _sendCode() async {
    final message = await controller.requestResetCode();

    if (!mounted || message == null) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );

    if (controller.requestSuccess.value) {
      context.screenPush(
        OtpVerifyScreen(
          phone: controller.phone,
          purpose: OtpPurpose.resetPassword,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      Navigator.of(context).maybePop();
                    },
                    icon: const Icon(Icons.arrow_back_ios),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Image.asset(Assets.images.logo.path),
                        ),

                        verticalSpace(10),
                        Center(child: Text("Forgot Password", style: context.textTheme.headlineLarge,)),
                        verticalSpace(10),
                        Center(
                          child: Text("Don't worry! It happens. Enter your email or phone number and we'll send you a reset code.",
                            style: context.textTheme.bodySmall,),
                        ),
                        verticalSpace(20),
                        Center(
                          child: Transform.scale(
                              scale: context.isKeyboardClosed ? 1.0 : 0.7,
                              child: SvgPicture.asset(Assets.images.forgotPassImg,)
                          ),
                        ),
                        Text("Enter Phone", style: context.textTheme.labelLarge),
                        verticalSpace(5),
                        TextField(
                          controller: controller.phoneController,
                          keyboardType: TextInputType.phone,
                          cursorColor: context.colorScheme.onSurface,
                          decoration: InputDecoration(
                            hintText: "+8801875976488",
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            contentPadding: const EdgeInsets.all(16),
                          ),
                        ),
                        verticalSpace(20),
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10.r),
                              gradient: LinearGradient(
                                  colors: [gradientBlue, gradientPurple]
                              )
                          ),
                          child: Obx(
                                () => ElevatedButton(
                              onPressed: controller.isLoading.value ? null : _sendCode,
                              child: controller.isLoading.value
                                  ? SizedBox(
                                width: 20.w,
                                height: 20.h,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                                  : const Text("Send Code"),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
              )
            ],
          )
      ),
    );
  }
}
