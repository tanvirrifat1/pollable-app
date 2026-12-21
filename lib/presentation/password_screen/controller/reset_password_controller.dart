import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../domain/usecases/reset_password_usecase.dart';

class ResetPasswordController extends GetxController {
  final ResetPasswordUseCase resetPasswordUseCase;

  ResetPasswordController({
    required this.resetPasswordUseCase,
  });

  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  final isLoading = false.obs;
  final resetSuccess = false.obs;

  Future<String?> resetPassword({
    required String phone,
    required String resetSecret,
  }) async {
    resetSuccess.value = false;

    final password = passwordController.text.trim();
    final confirmPassword = confirmPasswordController.text.trim();

    if (password.isEmpty || confirmPassword.isEmpty) {
      return 'Please enter password and confirm password';
    }

    if (password != confirmPassword) {
      return 'Password and confirm password do not match';
    }

    try {
      isLoading.value = true;

      final result = await resetPasswordUseCase(
        phone: phone,
        resetSecret: resetSecret,
        newPassword: password,
      );

      resetSuccess.value = result.success;
      return result.message;
    } catch (e) {
      resetSuccess.value = false;
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }
}