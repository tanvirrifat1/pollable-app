import 'package:country_picker/country_picker.dart';
import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/data/providers/auth_provider.dart';
import 'package:davebarzz/data/repositories/auth_repository_impl.dart';
import 'package:davebarzz/domain/usecases/register_usecase.dart';
import 'package:davebarzz/gen/assets.gen.dart';
import 'package:davebarzz/presentation/otp/otp_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../main.dart';
import 'controller/sign_up_controller.dart';

class SignUp extends StatefulWidget {
  const SignUp({super.key});

  @override
  State<SignUp> createState() => _SignUpState();
}

class _SignUpState extends State<SignUp> {
  late bool isDark;
  late Country country;

  late final SignUpController controller;

  void showPicker() {
    showCountryPicker(
      context: context,
      onSelect: (country) {
        setState(() {
          this.country = country;
          if (controller.phoneController.text.trim().isEmpty ||
              controller.phoneController.text.trim().startsWith('+')) {
            controller.phoneController.text = '+${country.phoneCode}';
            controller.phoneController.selection = TextSelection.fromPosition(
              TextPosition(offset: controller.phoneController.text.length),
            );
          }
        });
      },
    );
  }

  @override
  void initState() {
    super.initState();
    isDark = themeManager.themeMode == ThemeMode.dark;
    country = CountryParser.parse('US');

    controller = Get.put(
      SignUpController(
        registerUseCase: RegisterUseCase(
          repository: AuthRepositoryImpl(
            authProvider: AuthProvider(),
          ),
        ),
      ),
    );

    if (controller.phoneController.text.trim().isEmpty) {
      controller.phoneController.text = '+${country.phoneCode}';
    }
  }

  Future<void> _handleRegister() async {
    final message = await controller.register();

    if (!mounted || message == null) return;
    print(controller.registerSuccess.value);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );

    if (controller.registerSuccess.value) {
      context.screenPush(
        OtpVerifyScreen(
          phone: controller.registeredPhone.value,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Form(
          key: controller.formKey,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () {
                        context.screenPop();
                      },
                      icon: const Icon(Icons.arrow_back_ios),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                    Switch.adaptive(
                      value: themeManager.themeMode == ThemeMode.dark,
                      onChanged: (v) {
                        themeManager.toggleTheme();
                      },
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(left: 16, right: 16, bottom: 15),
                  physics: const ClampingScrollPhysics(),
                  keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      verticalSpace(20),
                      Center(
                        child: Image.asset(Assets.images.logo.path, scale: 4,),
                      ),
                      verticalSpace(25),
                      Center(
                        child: Column(
                          children: [
                            Text(
                              "Get Started",
                              style: context.headlineLarge,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              "Create your new account",
                              style: context.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      verticalSpace(28),
                      Text(
                        "Username",
                        style: context.labelMedium,
                      ),
                      verticalSpace(8),
                      TextFormField(
                        controller: controller.usernameController,
                        cursorColor: context.colorScheme.onSurface,
                        validator: controller.validateUsername,
                        decoration: InputDecoration(
                          hintText: "Enter your username",
                          hintStyle: context.bodyMedium?.copyWith(
                            color: context.colorScheme.onSurface.withAlpha(
                              ContextExtension(context).isDarkMode ? 60 : 150,
                            ),
                          ),
                          // prefixIcon: const Icon(Icons.email),
                        ),
                      ),
                      verticalSpace(20),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "First Name",
                                  style: context.labelMedium,
                                ),
                                verticalSpace(8),
                                TextFormField(
                                  controller: controller.firstNameController,
                                  cursorColor: context.colorScheme.onSurface,
                                  validator: controller.validateFirstName,
                                  decoration: InputDecoration(
                                    hintText: "John",
                                    hintStyle: context.bodyMedium?.copyWith(
                                      color: context.colorScheme.onSurface
                                          .withAlpha(
                                        ContextExtension(context).isDarkMode ? 60 : 150,
                                      ),
                                    ),
                                    // prefixIcon: const Icon(Icons.person),
                                  ),
                                ),
                                verticalSpace(20),
                              ],
                            ),
                          ),
                          horizontalSpace(10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Last Name",
                                  style: context.labelMedium,
                                ),
                                verticalSpace(8),
                                TextFormField(
                                  controller: controller.lastNameController,
                                  cursorColor: context.colorScheme.onSurface,
                                  validator: controller.validateLastName,
                                  decoration: InputDecoration(
                                    hintText: "Doe",
                                    hintStyle: context.bodyMedium?.copyWith(
                                      color: context.colorScheme.onSurface
                                          .withAlpha(
                                        ContextExtension(context).isDarkMode ? 60 : 150,
                                      ),
                                    ),
                                    // prefixIcon: const Icon(Icons.person),
                                  ),
                                ),
                                verticalSpace(20),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Phone",
                            style: context.labelMedium,
                          ),
                          verticalSpace(8),
                          Row(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: context.colorScheme.outline,
                                  ),
                                  borderRadius: BorderRadius.circular(10.r),
                                ),
                                padding: const EdgeInsets.only(
                                  top: 10,
                                  bottom: 10,
                                  left: 10,
                                  right: 5,
                                ),
                                child: InkWell(
                                  onTap: showPicker,
                                  child: Row(
                                    children: [
                                      Text(
                                        country.flagEmoji,
                                        style: context.headlineLarge,
                                      ),
                                      horizontalSpace(6),
                                      const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              horizontalSpace(10),
                              Expanded(
                                child: TextFormField(
                                  controller: controller.phoneController,
                                  cursorColor: context.colorScheme.onSurface,
                                  validator: controller.validatePhone,
                                  keyboardType: TextInputType.phone,
                                  decoration: InputDecoration(
                                    hintText: "019xxxx",
                                    hintStyle: context.bodyMedium?.copyWith(
                                      color: context.colorScheme.onSurface
                                          .withAlpha(
                                        ContextExtension(context).isDarkMode ? 60 : 150,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      verticalSpace(20),
                      Row(
                        children: [
                          Expanded(
                            child: Obx(
                                  () => Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Password",
                                    style: context.labelMedium,
                                  ),
                                  verticalSpace(8),
                                  TextFormField(
                                    controller: controller.passwordController,
                                    cursorColor: context.colorScheme.onSurface,
                                    style: context.bodyMedium,
                                    obscureText:
                                    controller.obscurePassword.value,
                                    validator: controller.validatePassword,
                                    decoration: InputDecoration(
                                      hintText: "********",
                                      hintStyle: context.bodyMedium?.copyWith(
                                        color: context.colorScheme.onSurface
                                            .withAlpha(
                                          ContextExtension(context).isDarkMode ? 60 : 150,
                                        ),
                                      ),
                                      prefixIcon: const Icon(Icons.lock),
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          controller.obscurePassword.value
                                              ? Icons.visibility
                                              : Icons.visibility_off,
                                        ),
                                        onPressed: controller
                                            .togglePasswordVisibility,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          horizontalSpace(10),
                          Expanded(
                            child: Obx(
                                  () => Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Confirm Password",
                                    style: context.labelMedium,
                                  ),
                                  verticalSpace(8),
                                  TextFormField(
                                    controller:
                                    controller.confirmPasswordController,
                                    cursorColor: context.colorScheme.onSurface,
                                    style: context.bodyMedium,
                                    obscureText: controller
                                        .obscureConfirmPassword.value,
                                    validator:
                                    controller.validateConfirmPassword,
                                    decoration: InputDecoration(
                                      hintText: "********",
                                      hintStyle: context.bodyMedium?.copyWith(
                                        color: context.colorScheme.onSurface
                                            .withAlpha(
                                          ContextExtension(context).isDarkMode ? 60 : 150,
                                        ),
                                      ),
                                      prefixIcon: const Icon(Icons.lock),
                                      suffixIcon: IconButton(
                                        icon: Icon(
                                          controller
                                              .obscureConfirmPassword.value
                                              ? Icons.visibility
                                              : Icons.visibility_off,
                                        ),
                                        onPressed: controller
                                            .toggleConfirmPasswordVisibility,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Obx(
                            () => Row(
                          children: [
                            Container(
                              width: 22.w,
                              height: 22.h,
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: context.colorScheme.outline,
                                ),
                                borderRadius: BorderRadius.circular(4.r),
                              ),
                              child: Checkbox(
                                value: controller.agreeTerms.value,
                                onChanged: controller.toggleAgreeTerms,
                              ),
                            ),
                            SizedBox(width: 8.w),
                            Flexible(
                              child: Text(
                                "I agree to the Terms & Conditions and Privacy Policy",
                                style: context.bodyMedium?.copyWith(fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            "Already have an account?",
                            style: context.bodyMedium,
                          ),
                          TextButton(
                            onPressed: () {
                              Get.back();
                            },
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
                                'Sign In ',
                                style: context.bodyMedium,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Obx(
                            () => Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10.r),
                            gradient: LinearGradient(
                              colors: [gradientBlue, gradientPurple],
                            ),
                          ),
                          child: ElevatedButton(
                            onPressed: controller.isLoading.value
                                ? null
                                : _handleRegister,
                            child: controller.isLoading.value
                                ? SizedBox(
                              width: 20.w,
                              height: 20.h,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                                : const Text("Sign Up"),
                          ),
                        ),
                      ),
                    ],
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