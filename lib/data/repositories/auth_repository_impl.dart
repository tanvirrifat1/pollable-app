import 'package:get/get.dart';

import '../../domain/entities/auth/login_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/auth/login_request_model.dart';
import '../models/auth/login_response_model.dart';
import '../models/auth/otp_request_model.dart';
import '../models/auth/otp_response_model.dart';
import '../models/auth/register_request_model.dart';
import '../models/auth/register_response_model.dart';
import '../models/auth/reset_password_response_model.dart';
import '../providers/auth_provider.dart';

class AuthRepositoryImpl implements AuthRepository {
  final AuthProvider authProvider;

  AuthRepositoryImpl({
    required this.authProvider,
  });

  @override
  Future<LoginEntity> login({
    required String phone,
    required String password,
  }) async {
    final response = await authProvider.login(
      LoginRequestModel(phone: phone, password: password),
    );

    final body = response.body;
    print(body);

    if (body is Map<String, dynamic>) {
      if (response.isOk && body['success'] == true) {
        return LoginResponseModel.fromJson(body);
      }
      throw _errorMessage(body, 'Login failed');
    }

    throw _noBodyMessage(response);
  }

  @override
  Future<RegisterResponseModel> register({
    required String username,
    required String name,
    required String phone,
    required String password,
  }) async {
    final response = await authProvider.register(
      RegisterRequestModel(
        username: username,
        name: name,
        phone: phone,
        password: password,
      ),
    );

    final body = response.body;
    print(body);

    if (body is Map<String, dynamic>) {
      if (response.isOk && body['success'] == true) {
        return RegisterResponseModel.fromJson(body);
      }
      throw _errorMessage(body, 'Registration failed');
    }

    throw _noBodyMessage(response);
  }

  @override
  Future<OtpResponseModel> resendOtp({
    required String phone,
  }) async {
    final response = await authProvider.otpVerify(
      OtpRequestModel(
        action: 'resend_otp',
        phone: phone,
      ),
    );

    final body = response.body;

    if (body is Map<String, dynamic>) {
      if (response.isOk && body['success'] == true) {
        return OtpResponseModel.fromJson(body);
      }
      throw _errorMessage(body, 'Failed to resend OTP');
    }

    throw _noBodyMessage(response);
  }

  @override
  Future<OtpResponseModel> verifyAccountOtp({
    required String phone,
    required String otp,
  }) async {
    final response = await authProvider.otpVerify(
      OtpRequestModel(
        action: 'account_verify',
        phone: phone,
        otp: otp,
      ),
    );

    final body = response.body;

    if (body is Map<String, dynamic>) {
      if (response.isOk && body['success'] == true) {
        return OtpResponseModel.fromJson(body);
      }
      throw _errorMessage(body, 'OTP verification failed');
    }

    throw _noBodyMessage(response);
  }

  @override
  Future<ResetPasswordResponseModel> requestPasswordReset({
    required String phone,
  }) {
    return authProvider.requestPasswordReset(phone: phone);
  }

  @override
  Future<ResetPasswordResponseModel> verifyResetOtp({
    required String phone,
    required String otp,
  }) {
    return authProvider.verifyResetOtp(phone: phone, otp: otp);
  }

  @override
  Future<ResetPasswordResponseModel> resetPassword({
    required String phone,
    required String resetSecret,
    required String newPassword,
  }) {
    return authProvider.resetPassword(
      phone: phone,
      resetSecret: resetSecret,
      newPassword: newPassword,
    );
  }

  /// Prefer the first field error from `error.details` (e.g. "custom user with
  /// this username already exists.") over the generic top-level message.
  String _errorMessage(Map<String, dynamic> body, String fallback) {
    final error = body['error'];
    final details = error is Map ? error['details'] : null;
    if (details is Map && details.isNotEmpty) {
      final first = details.values.first;
      final msg = first is List && first.isNotEmpty ? first.first : first;
      if (msg != null && msg.toString().trim().isNotEmpty) {
        return msg.toString();
      }
    }
    return (body['message'] ?? fallback).toString();
  }

  String _noBodyMessage(Response response) {
    if (response.statusCode == null) {
      return 'Could not connect to the server. Check your internet connection.';
    }
    return 'Invalid server response (${response.statusCode})';
  }
}
