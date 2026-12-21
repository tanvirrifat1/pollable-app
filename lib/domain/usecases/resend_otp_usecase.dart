import '../../data/models/auth/otp_response_model.dart';
import '../repositories/auth_repository.dart';

class ResendOtpUseCase {
  final AuthRepository repository;

  ResendOtpUseCase({
    required this.repository,
  });

  Future<OtpResponseModel> call({
    required String phone,
  }) {
    return repository.resendOtp(phone: phone);
  }
}