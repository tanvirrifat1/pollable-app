import 'package:country_picker/country_picker.dart';
import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/gen/assets.gen.dart';
import 'package:davebarzz/presentation/common_widgets/common_widgets.dart';
import 'package:davebarzz/presentation/password_screen/forgot_password_screen.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';

import '../../config/utils.dart';
import '../../data/providers/auth_provider.dart';
import '../../data/providers/device_token_provider.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/device_token_repository_impl.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/register_device_token_usecase.dart';
import '../../main.dart';
import '../../services/push_notification_service.dart';
import '../../services/secure_storage_service.dart';
import '../common_widgets/bottom_nav_shell.dart';
import '../sign_up/sign_up.dart';
import 'controller/sign_in_controller.dart';
import 'package:davebarzz/presentation/common_widgets/bottom_nav_controller.dart';

class SignIn extends StatefulWidget {
  const SignIn({super.key});

  @override
  State<SignIn> createState() => _SignInState();
}

class _SignInState extends State<SignIn> {
  late final SignInController controller;
  late final String _controllerTag;

  late bool isDark;
  late Country country;

  late final RegisterDeviceTokenUseCase registerDeviceTokenUseCase;
  late final PushNotificationService pushNotificationService;
  late final SecureStorageService secureStorageService;

  @override
  void initState() {
    super.initState();

    _controllerTag = UniqueKey().toString();

    isDark = themeManager.themeMode == ThemeMode.dark;

    secureStorageService = Get.isRegistered<SecureStorageService>()
        ? Get.find<SecureStorageService>()
        : SecureStorageService();

    pushNotificationService = PushNotificationService();

    country = CountryParser.parse('US');

    registerDeviceTokenUseCase = RegisterDeviceTokenUseCase(
      repository: DeviceTokenRepositoryImpl(
        provider: DeviceTokenProvider(
          secureStorageService: secureStorageService,
        ),
      ),
    );

    controller = Get.put(
      SignInController(
        loginUseCase: LoginUseCase(
          repository: AuthRepositoryImpl(
            authProvider: AuthProvider(),
          ),
        ),
        secureStorage: secureStorageService,
      ),
      tag: _controllerTag,
    );

    if (controller.phoneController.text.trim().isEmpty) {
      controller.phoneController.text = '+${country.phoneCode}';
    }
  }

  Future<void> _registerDeviceTokenWithRetry({int maxRetries = 3}) async {
    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        await pushNotificationService.requestPermission();

        await Future.delayed(Duration(seconds: attempt * 2));

        final token = await pushNotificationService.getDeviceToken();
        final deviceType = pushNotificationService.getDeviceType();
        final deviceName = await pushNotificationService.getDeviceName();

        if (token != null && token.isNotEmpty) {
          final success = await registerDeviceTokenUseCase(
            token: token,
            deviceType: deviceType,
            deviceName: deviceName,
          );

          debugPrint('Device token registered: $success | Token: $token');
          return;
        }
      } on FirebaseException catch (e) {
        debugPrint('Attempt $attempt failed: ${e.code} — ${e.message}');

        if (attempt == maxRetries) {
          debugPrint('All $maxRetries token registration attempts failed.');
        }
      } catch (e) {
        debugPrint('Attempt $attempt — unexpected error: $e');

        if (attempt == maxRetries) {
          debugPrint('Giving up after $maxRetries attempts.');
        }
      }
    }
  }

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

  Future<void> _handleLogin() async {
    final message = await controller.login();

    if (!mounted) return;

    if (message != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    if (!controller.loginSuccess.value) return;

    // No push notifications on web (Firebase isn't set up there).
    if (!kIsWeb) _registerDeviceTokenWithRetry();

    if (!mounted) return;

    // The tab controller outlives logout: always land on Home after login.
    if (Get.isRegistered<BottomNavController>()) {
      Get.find<BottomNavController>().changeIndex(0);
    }

    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const BottomNavShell(),
      ),
          (route) => false,
    );
  }

  @override
  void dispose() {
    if (Get.isRegistered<SignInController>(tag: _controllerTag)) {
      Get.delete<SignInController>(tag: _controllerTag);
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox.shrink(),
                  Switch.adaptive(
                    value: themeManager.themeMode == ThemeMode.dark,
                    onChanged: (v) {
                      themeManager.toggleTheme();
                      setState(() {});
                    },
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Form(
                    key: controller.formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        verticalSpace(20),
                        Center(
                          child: Image.asset(
                            Assets.images.logo.path,
                            scale: 4,
                          ),
                        ),
                        verticalSpace(25),
                        Center(
                          child: Column(
                            children: [
                              Text(
                                'Welcome Back',
                                style: ContextExtension(context)
                                    .textTheme
                                    .headlineLarge,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Login to your account',
                                style: ContextExtension(context)
                                    .textTheme
                                    .bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        verticalSpace(28),
                        Text(
                          'Enter Phone',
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
                                keyboardType: TextInputType.phone,
                                cursorColor: context.colorScheme.onSurface,
                                validator: controller.validatePhone,
                                decoration: InputDecoration(
                                  hintText: '019xxxx',
                                  hintStyle: context.bodyMedium?.copyWith(
                                    color:
                                    context.colorScheme.onSurface.withAlpha(
                                      ContextExtension(context).isDarkMode
                                          ? 60
                                          : 150,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        verticalSpace(20),
                        Text(
                          'Password',
                          style: context.labelMedium,
                        ),
                        verticalSpace(8),
                        Obx(
                              () => TextFormField(
                            controller: controller.passwordController,
                            cursorColor: context.colorScheme.onSurface,
                            style: context.bodyMedium,
                            obscureText: controller.obscurePassword.value,
                            validator: controller.validatePassword,
                            decoration: InputDecoration(
                              hintText: '********',
                              hintStyle: context.bodyMedium?.copyWith(
                                color: context.colorScheme.onSurface.withAlpha(
                                  ContextExtension(context).isDarkMode
                                      ? 60
                                      : 150,
                                ),
                              ),
                              prefixIcon: const Icon(Icons.lock),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  controller.obscurePassword.value
                                      ? Icons.visibility
                                      : Icons.visibility_off,
                                ),
                                onPressed: controller.togglePasswordVisibility,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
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
                                      value: controller.rememberMe.value,
                                      onChanged: controller.toggleRememberMe,
                                    ),
                                  ),
                                  SizedBox(width: 8.w),
                                  Text(
                                    'Remember Me',
                                    style: context.bodyMedium,
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                context.screenPush(
                                  const ForgotPasswordScreen(),
                                );
                              },
                              child: ShaderMask(
                                blendMode: BlendMode.srcIn,
                                shaderCallback: (Rect bounds) {
                                  return const LinearGradient(
                                    colors: [gradientBlue, gradientPurple],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ).createShader(bounds);
                                },
                                child: Text(
                                  'Forgot Password?',
                                  style: context.bodyMedium,
                                ),
                              ),
                            ),
                          ],
                        ),
                        verticalSpace(20),
                        Obx(
                              () => Container(
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10.r),
                              gradient: const LinearGradient(
                                colors: [
                                  gradientBlue,
                                  gradientPurple,
                                ],
                              ),
                            ),
                            child: ElevatedButton(
                              onPressed: controller.isLoading.value
                                  ? null
                                  : _handleLogin,
                              child: controller.isLoading.value
                                  ? const SizedBox(
                                height: 22,
                                width: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                                  : const Text('Sign In'),
                            ),
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              "Don't have an account?",
                              style: context.bodyMedium,
                            ),
                            TextButton(
                              onPressed: () {
                                context.screenPush(const SignUp());
                              },
                              child: ShaderMask(
                                blendMode: BlendMode.srcIn,
                                shaderCallback: (Rect bounds) {
                                  return const LinearGradient(
                                    colors: [gradientBlue, gradientPurple],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ).createShader(bounds);
                                },
                                child: Text(
                                  'Sign Up',
                                  style: ContextExtension(context)
                                      .textTheme
                                      .bodyMedium,
                                ),
                              ),
                            ),
                          ],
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