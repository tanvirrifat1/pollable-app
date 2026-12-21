import '../../data/models/auth/reset_password_response_model.dart';
import '../repositories/auth_repository.dart';

class ResetPasswordUseCase {
  final AuthRepository repository;

  ResetPasswordUseCase({required this.repository});

  Future<ResetPasswordResponseModel> call({
    required String phone,
    required String resetSecret,
    required String newPassword,
  }) {
    return repository.resetPassword(
      phone: phone,
      resetSecret: resetSecret,
      newPassword: newPassword,
    );
  }
}