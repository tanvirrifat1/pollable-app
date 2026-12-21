import '../../data/models/auth/reset_password_response_model.dart';
import '../repositories/auth_repository.dart';

class VerifyResetOtpUseCase {
  final AuthRepository repository;

  VerifyResetOtpUseCase({required this.repository});

  Future<ResetPasswordResponseModel> call({
    required String phone,
    required String otp,
  }) {
    return repository.verifyResetOtp(phone: phone, otp: otp);
  }
}