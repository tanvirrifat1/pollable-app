import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../domain/usecases/resend_otp_usecase.dart';
import '../../../domain/usecases/verify_account_otp_usecase.dart';
import '../../../domain/usecases/verify_reset_otp_usecase.dart';
import '../../../services/secure_storage_service.dart';

class OtpVerifyController extends GetxController {
  final ResendOtpUseCase resendOtpUseCase;
  final VerifyAccountOtpUseCase verifyAccountOtpUseCase;
  final SecureStorageService secureStorageService;
  final VerifyResetOtpUseCase verifyResetOtpUseCase;

  OtpVerifyController({
    required this.resendOtpUseCase,
    required this.verifyAccountOtpUseCase,
    required this.secureStorageService,
    required this.verifyResetOtpUseCase,
  });

  final List<TextEditingController> otpControllers =
  List.generate(6, (_) => TextEditingController());

  final isSubmitting = false.obs;
  final isResending = false.obs;
  final verifySuccess = false.obs;

  final secondsLeft = 120.obs;
  Timer? _timer;

  String phone = '';

  final resetSecret = ''.obs;

  void initializePhone(String value) {
    phone = value;
    startTimer();
  }

  void startTimer() {
    _timer?.cancel();
    secondsLeft.value = 120;

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (secondsLeft.value > 0) {
        secondsLeft.value--;
      } else {
        timer.cancel();
      }
    });
  }

  String get otpCode {
    return otpControllers.map((e) => e.text.trim()).join();
  }

  Future<String?> resendOtp() async {
    if (phone.isEmpty) {
      return 'Phone number is missing';
    }

    try {
      isResending.value = true;

      final result = await resendOtpUseCase(phone: phone);
      startTimer();
      return result.message;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isResending.value = false;
    }
  }

  Future<String?> verifyOtp() async {
    verifySuccess.value = false;

    if (phone.isEmpty) {
      return 'Phone number is missing';
    }

    if (otpCode.length != 6) {
      return 'Please enter the 6-digit OTP';
    }

    try {
      isSubmitting.value = true;

      final result = await verifyAccountOtpUseCase(
        phone: phone,
        otp: otpCode,
      );

      await secureStorageService.saveTokens(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
      );

      verifySuccess.value = true;
      return result.message;
    } catch (e) {
      verifySuccess.value = false;
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<String?> verifyResetOtp() async {
    verifySuccess.value = false;

    if (phone.isEmpty) {
      return 'Phone number is missing';
    }

    if (otpCode.length != 6) {
      return 'Please enter the 6-digit OTP';
    }

    try {
      isSubmitting.value = true;

      final result = await verifyResetOtpUseCase(
        phone: phone,
        otp: otpCode,
      );

      final secret = result.resetSecret;

      if (secret == null) {
        verifySuccess.value = false;
        return 'Reset secret not found';
      }

      resetSecret.value = secret.toString();
      verifySuccess.value = true;

      return result.message;
    } catch (e) {
      verifySuccess.value = false;
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isSubmitting.value = false;
    }
  }

  @override
  void onClose() {
    _timer?.cancel();
    for (final controller in otpControllers) {
      controller.dispose();
    }
    super.onClose();
  }
}