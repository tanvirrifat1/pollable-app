import '../repositories/profile_repository.dart';

class DeleteProfileUseCase {
  final ProfileRepository repository;

  DeleteProfileUseCase({
    required this.repository,
  });

  Future<void> call({required String password, String? reason}) async {
    await repository.deleteProfile(password: password, reason: reason);
  }
}