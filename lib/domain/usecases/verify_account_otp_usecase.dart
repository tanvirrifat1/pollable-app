import '../../data/models/auth/otp_response_model.dart';
import '../repositories/auth_repository.dart';

class VerifyAccountOtpUseCase {
  final AuthRepository repository;

  VerifyAccountOtpUseCase({
    required this.repository,
  });

  Future<OtpResponseModel> call({
    required String phone,
    required String otp,
  }) {
    return repository.verifyAccountOtp(
      phone: phone,
      otp: otp,
    );
  }
}