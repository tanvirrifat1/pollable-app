import 'package:davebarzz/config/context_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';

import '../../config/colors.dart';
import '../../config/utils.dart';
import '../../data/providers/auth_provider.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/usecases/reset_password_usecase.dart';
import '../../gen/assets.gen.dart';
import '../../main.dart';
import '../sign_in/sign_in.dart';
import 'controller/reset_password_controller.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String phone;
  final String resetSecret;

  const ResetPasswordScreen({
    super.key,
    required this.phone,
    required this.resetSecret,
  });

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  bool obscurePassword = true;
  late final ResetPasswordController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.put(
      ResetPasswordController(
        resetPasswordUseCase: ResetPasswordUseCase(
          repository: AuthRepositoryImpl(
            authProvider: AuthProvider(),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmResetPassword() async {
    final message = await controller.resetPassword(
      phone: widget.phone,
      resetSecret: widget.resetSecret,
    );

    if (!mounted || message == null) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );

    if (controller.resetSuccess.value) {
      context.screenPush(const SignIn());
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
                      context.screenPop();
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
                      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Image.asset(Assets.images.logo.path),
                          ),

                          verticalSpace(10),
                          Center(child: Text("Set Your Password", style: context.textTheme.headlineLarge,)),
                          verticalSpace(10),
                          Center(
                            child: Text("In order to keep your account safe you need to create a strong password.",
                              textAlign: TextAlign.center,
                              style: context.textTheme.bodySmall,),
                          ),
                          verticalSpace(20),
                          Text("Password", style: context.textTheme.labelLarge,),
                          verticalSpace(5),
                          TextField(
                            controller: controller.passwordController,
                            cursorColor: context.colorScheme.onSurface,
                            style: context.textTheme.bodyMedium,
                            obscureText: obscurePassword,
                            decoration: InputDecoration(
                              hintText: "********",
                              hintStyle: context.textTheme.bodyMedium?.copyWith(color: context.colorScheme.onSurface.withAlpha(
                                  context.isDarkMode ? 60 : 150
                              )),
                              prefixIcon: const Icon(Icons.lock),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  obscurePassword
                                      ? Icons.visibility
                                      : Icons.visibility_off,
                                ),
                                onPressed: () =>
                                    setState(() => obscurePassword = !obscurePassword),
                              ),
                            ),
                          ),
                          verticalSpace(10),
                          Text("Confirm Password", style: context.textTheme.labelLarge,),
                          verticalSpace(5),
                          TextField(
                            controller: controller.confirmPasswordController,
                            cursorColor: context.colorScheme.onSurface,
                            style: context.textTheme.bodyMedium,
                            obscureText: obscurePassword,
                            decoration: InputDecoration(
                              hintText: "********",
                              hintStyle: context.textTheme.bodyMedium?.copyWith(color: context.colorScheme.onSurface.withAlpha(
                                  context.isDarkMode ? 60 : 150
                              )),
                              prefixIcon: const Icon(Icons.lock),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  obscurePassword
                                      ? Icons.visibility
                                      : Icons.visibility_off,
                                ),
                                onPressed: () =>
                                    setState(() => obscurePassword = !obscurePassword),
                              ),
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
                                onPressed: controller.isLoading.value ? null : _confirmResetPassword,
                                child: controller.isLoading.value
                                    ? SizedBox(
                                  width: 20.w,
                                  height: 20.h,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                                    : const Text("Confirm"),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
              )
            ],
          )
      ),
    );
  }
}
