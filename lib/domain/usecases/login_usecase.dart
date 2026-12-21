import '../entities/auth/login_entity.dart';
import '../repositories/auth_repository.dart';

class LoginUseCase {
  final AuthRepository repository;

  LoginUseCase({
    required this.repository,
  });

  Future<LoginEntity> call({
    required String phone,
    required String password,
  }) {
    return repository.login(
      phone: phone,
      password: password,
    );
  }
}