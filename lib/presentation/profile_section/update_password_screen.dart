import 'package:davebarzz/config/context_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart' hide ContextExtensionss;

import '../../config/colors.dart';
import '../../config/utils.dart';
import '../../data/providers/profile_provider.dart';
import '../../services/secure_storage_service.dart';

class UpdatePasswordScreen extends StatefulWidget {
  const UpdatePasswordScreen({super.key});

  @override
  State<UpdatePasswordScreen> createState() => _UpdatePasswordScreenState();
}

class _UpdatePasswordScreenState extends State<UpdatePasswordScreen> {
  static const int _minPasswordLength = 6;

  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  bool obscurePassword = true;
  bool _isSubmitting = false;

  ProfileProvider get _provider {
    if (Get.isRegistered<ProfileProvider>()) return Get.find<ProfileProvider>();
    return ProfileProvider(
      secureStorageService: Get.isRegistered<SecureStorageService>()
          ? Get.find<SecureStorageService>()
          : SecureStorageService(),
    );
  }

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  String? _validateCurrent(String? value) {
    if ((value ?? '').isEmpty) return 'Current password is required';
    return null;
  }

  String? _validateNew(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'New password is required';
    if (v.length < _minPasswordLength) {
      return 'Password must be at least $_minPasswordLength characters';
    }
    if (v == _currentController.text) {
      return 'New password must be different from the current one';
    }
    return null;
  }

  String? _validateConfirm(String? value) {
    if ((value ?? '').isEmpty) return 'Please confirm your new password';
    if (value != _newController.text) return 'Passwords do not match';
    return null;
  }

  String _messageFrom(Response<dynamic> response, String fallback) {
    final body = response.body;
    if (body is Map) {
      final error = body['error'];
      final details = error is Map ? error['details'] : null;
      if (details is Map && details.isNotEmpty) {
        final first = details.values.first;
        if (first is List && first.isNotEmpty) return first.first.toString();
      }
      final message = body['message'];
      if (message is String && message.trim().isNotEmpty) return message;
    }
    if (response.statusCode == null) {
      return 'Could not connect to the server. Please try again.';
    }
    return fallback;
  }

  void _showSnack(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_isSubmitting || !(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    try {
      final response = await _provider.changePassword(
        oldPassword: _currentController.text,
        newPassword: _newController.text,
      );
      if (!mounted) return;

      final body = response.body;
      final ok = response.statusCode == 200 &&
          (body is! Map || body['success'] != false);
      if (ok) {
        _showSnack('Password changed successfully');
        context.screenPop();
      } else {
        _showSnack(_messageFrom(response, 'Failed to change password'));
      }
    } catch (_) {
      if (mounted) _showSnack('Failed to change password');
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Widget _passwordField({
    required TextEditingController controller,
    required String? Function(String?) validator,
    TextInputAction action = TextInputAction.next,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      textInputAction: action,
      onFieldSubmitted: action == TextInputAction.done ? (_) => _submit() : null,
      cursorColor: context.colorScheme.onSurface,
      style: context.textTheme.bodyMedium,
      obscureText: obscurePassword,
      decoration: InputDecoration(
        hintText: "********",
        hintStyle: context.textTheme.bodyMedium?.copyWith(
          color: context.colorScheme.onSurface
              .withAlpha(context.isDarkMode ? 60 : 150),
        ),
        prefixIcon: const Icon(Icons.lock),
        suffixIcon: IconButton(
          icon: Icon(obscurePassword ? Icons.visibility : Icons.visibility_off),
          onPressed: () => setState(() => obscurePassword = !obscurePassword),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(onPressed: () => context.screenPop(), icon: Icon(Icons.arrow_back_ios_new)),
        title: Text("Change Password", style: context.textTheme.headlineMedium,),
        centerTitle: true,
        backgroundColor: context.colorScheme.surface,
        scrolledUnderElevation: 0,
      ),
      body: Column(
        children: [
          Divider(color: context.colorScheme.outline,),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 20.h),
                children: [
                  Text("Update Your Password?", style: context.textTheme.headlineMedium,),
                  verticalSpace(25),
                  Text("Current Password", style: context.textTheme.labelLarge,),
                  verticalSpace(5),
                  _passwordField(
                    controller: _currentController,
                    validator: _validateCurrent,
                  ),
                  verticalSpace(10),
                  Text("New Password", style: context.textTheme.labelLarge,),
                  verticalSpace(5),
                  _passwordField(
                    controller: _newController,
                    validator: _validateNew,
                  ),
                  verticalSpace(10),
                  Text("Confirm Password", style: context.textTheme.labelLarge,),
                  verticalSpace(5),
                  _passwordField(
                    controller: _confirmController,
                    validator: _validateConfirm,
                    action: TextInputAction.done,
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
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? SizedBox(
                              height: 20.h,
                              width: 20.h,
                              child: const CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text("Update Password"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
