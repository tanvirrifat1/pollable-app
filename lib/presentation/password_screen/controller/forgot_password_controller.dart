import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../domain/usecases/request_password_reset_usecase.dart';

class ForgotPasswordController extends GetxController {
  final RequestPasswordResetUseCase requestPasswordResetUseCase;

  ForgotPasswordController({
    required this.requestPasswordResetUseCase,
  });

  final phoneController = TextEditingController();
  final isLoading = false.obs;
  final requestSuccess = false.obs;

  String get phone => phoneController.text.trim();

  Future<String?> requestResetCode() async {
    requestSuccess.value = false;

    if (phone.isEmpty) {
      return 'Please enter your phone number';
    }

    try {
      isLoading.value = true;

      final result = await requestPasswordResetUseCase(phone: phone);

      requestSuccess.value = result.success;
      return result.message;
    } catch (e) {
      requestSuccess.value = false;
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    phoneController.dispose();
    super.onClose();
  }
}