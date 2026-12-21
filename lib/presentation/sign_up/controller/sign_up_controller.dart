import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../domain/usecases/register_usecase.dart';

class SignUpController extends GetxController {
  final RegisterUseCase registerUseCase;

  SignUpController({
    required this.registerUseCase,
  });

  final formKey = GlobalKey<FormState>();

  final usernameController = TextEditingController();
  final firstNameController = TextEditingController();
  final lastNameController = TextEditingController();
  final phoneController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  final obscurePassword = true.obs;
  final obscureConfirmPassword = true.obs;
  final agreeTerms = false.obs;
  final isLoading = false.obs;
  final registerSuccess = false.obs;
  final registeredPhone = ''.obs;

  void togglePasswordVisibility() {
    obscurePassword.value = !obscurePassword.value;
  }

  void toggleConfirmPasswordVisibility() {
    obscureConfirmPassword.value = !obscureConfirmPassword.value;
  }

  void toggleAgreeTerms(bool? value) {
    agreeTerms.value = value ?? false;
  }

  String? validateUsername(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Username is required';
    }
    return null;
  }

  String? validateFirstName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'First name is required';
    }
    return null;
  }

  String? validateLastName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Last name is required';
    }
    return null;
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
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }
    if (value.length < 6) {
      return 'Password is too short';
    }
    return null;
  }

  String? validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Confirm password is required';
    }
    if (value != passwordController.text.trim()) {
      return 'Passwords do not match';
    }
    return null;
  }

  String _fullName() {
    return '${firstNameController.text.trim()} ${lastNameController.text.trim()}'
        .trim();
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

  Future<String?> register() async {
    registerSuccess.value = false;

    if (!(formKey.currentState?.validate() ?? false)) {
      return null;
    }

    if (!agreeTerms.value) {
      return 'Please agree to the Terms & Conditions and Privacy Policy';
    }

    try {
      isLoading.value = true;
      final formattedPhone = _formatPhoneNumber();

      final result = await registerUseCase(
        username: usernameController.text.trim(),
        name: _fullName(),
        phone: formattedPhone,
        password: passwordController.text.trim(),
      );

      registeredPhone.value = formattedPhone;
      registerSuccess.value = true;

      return 'Registration successful. Please verify OTP.';
    } catch (e) {
      registerSuccess.value = false;
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    usernameController.dispose();
    firstNameController.dispose();
    lastNameController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.onClose();
  }
}