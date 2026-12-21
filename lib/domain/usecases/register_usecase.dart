import '../../data/models/auth/register_response_model.dart';
import '../repositories/auth_repository.dart';

class RegisterUseCase {
  final AuthRepository repository;

  RegisterUseCase({
    required this.repository,
  });

  Future<RegisterResponseModel> call({
    required String username,
    required String name,
    required String phone,
    required String password,
  }) {
    return repository.register(
      username: username,
      name: name,
      phone: phone,
      password: password,
    );
  }
}