import 'package:get/get.dart';

import '../../config/api_constants.dart';
import '../models/auth/login_request_model.dart';
import '../models/auth/otp_request_model.dart';
import '../models/auth/register_request_model.dart';
import '../models/auth/reset_password_response_model.dart';
import '../services/captcha_service.dart';

class AuthProvider extends GetConnect {
  Future<Response<dynamic>> login(LoginRequestModel request) async {
    return post(
      ApiConstants.login,
      request.toJson(),
      headers: {'Content-Type': 'application/json'},
    );
  }

  Future<Response<dynamic>> register(RegisterRequestModel request) async {
    final body = request.toJson();
    final altcha = await CaptchaService().payload();
    if (altcha != null) body['altcha'] = altcha;
    return post(
      ApiConstants.register,
      body,
      headers: {'Content-Type': 'application/json'},
    );
  }

  Future<Response<dynamic>> otpVerify(OtpRequestModel request) async {
    return post(
      ApiConstants.otpVerify,
      request.toJson(),
      headers: {'Content-Type': 'application/json'},
    );
  }

  Future<ResetPasswordResponseModel> requestPasswordReset({
    required String phone,
  }) async {
    final altcha = await CaptchaService().payload();
    final response = await post(
      ApiConstants.password,
      {
        'action': 'reset_password_request',
        'phone': phone,
        if (altcha != null) 'altcha': altcha,
      },
      headers: {'Content-Type': 'application/json'},
    );

    return ResetPasswordResponseModel.fromJson(response.body);
  }

  Future<ResetPasswordResponseModel> verifyResetOtp({
    required String phone,
    required String otp,
  }) async {
    final response = await post(
      ApiConstants.resetOtpVerify,
      {
        'action': 'reset_request_activate',
        'phone': phone,
        'otp': otp,
      },
      headers: {'Content-Type': 'application/json'},
    );

    return ResetPasswordResponseModel.fromJson(response.body);
  }

  Future<ResetPasswordResponseModel> resetPassword({
    required String phone,
    required String resetSecret,
    required String newPassword,
  }) async {
    final response = await post(
      ApiConstants.password,
      {
        'action': 'reset_password',
        'phone': phone,
        'reset_secret': resetSecret,
        'new_password': newPassword,
      },
      headers: {'Content-Type': 'application/json'},
    );

    return ResetPasswordResponseModel.fromJson(response.body);
  }
}