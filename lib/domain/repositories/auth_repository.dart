import '../../data/models/auth/otp_response_model.dart';
import '../../data/models/auth/register_response_model.dart';
import '../../data/models/auth/reset_password_response_model.dart';
import '../entities/auth/login_entity.dart';

abstract class AuthRepository {
  Future<LoginEntity> login({
    required String phone,
    required String password,
  });

  Future<RegisterResponseModel> register({
    required String username,
    required String name,
    required String phone,
    required String password,
  });

  Future<OtpResponseModel> resendOtp({
    required String phone,
  });

  Future<OtpResponseModel> verifyAccountOtp({
    required String phone,
    required String otp,
  });

  Future<ResetPasswordResponseModel> requestPasswordReset({
    required String phone,
  });

  Future<ResetPasswordResponseModel> verifyResetOtp({
    required String phone,
    required String otp,
  });

  Future<ResetPasswordResponseModel> resetPassword({
    required String phone,
    required String resetSecret,
    required String newPassword,
  });
}