import '../../data/models/auth/reset_password_response_model.dart';
import '../repositories/auth_repository.dart';

class RequestPasswordResetUseCase {
  final AuthRepository repository;

  RequestPasswordResetUseCase({required this.repository});

  Future<ResetPasswordResponseModel> call({required String phone}) {
    return repository.requestPasswordReset(phone: phone);
  }
}