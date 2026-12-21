import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../domain/usecases/login_usecase.dart';
import '../../../services/secure_storage_service.dart';
import '../../../services/storage_service.dart';

class SignInController extends GetxController {
  final LoginUseCase loginUseCase;
  final SecureStorageService secureStorage;

  SignInController({
    required this.loginUseCase,
    required this.secureStorage,
  });

  final formKey = GlobalKey<FormState>();

  final phoneController = TextEditingController();
  final passwordController = TextEditingController();

  final isLoading = false.obs;
  final obscurePassword = true.obs;
  final rememberMe = true.obs;
  final loginSuccess = false.obs;

  void togglePasswordVisibility() {
    obscurePassword.value = !obscurePassword.value;
  }

  void toggleRememberMe(bool? value) {
    rememberMe.value = value ?? false;
  }

  String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }

    if (!value.trim().startsWith('+')) {
      return 'Phone number must start with +';
    }

    // The field is prefilled with the dial code (e.g. "+1"), so require actual digits after it.
    if (value.replaceAll(RegExp(r'[^0-9]'), '').length < 7) {
      return 'Enter a valid phone number';
    }

    return null;
  }

  String? validatePassword(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Password is required';
    }

    return null;
  }

  String _formatPhoneNumber() {
    String phone = phoneController.text.trim();
    final hasPlus = phone.startsWith('+');
    phone = phone.replaceAll(RegExp(r'[^0-9]'), '');

    if (hasPlus) {
      return '+$phone';
    }

    return phone;
  }

  Future<String?> login() async {
    loginSuccess.value = false;

    if (!(formKey.currentState?.validate() ?? false)) {
      return null;
    }

    try {
      isLoading.value = true;
      final formattedPhone = _formatPhoneNumber();

      final result = await loginUseCase(
        phone: formattedPhone,
        password: passwordController.text.trim(),
      );

      await secureStorage.saveTokens(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
      );

      loginSuccess.value = true;

      return result.message;
    } catch (e) {
      loginSuccess.value = false;
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    phoneController.dispose();
    passwordController.dispose();
    super.onClose();
  }
}