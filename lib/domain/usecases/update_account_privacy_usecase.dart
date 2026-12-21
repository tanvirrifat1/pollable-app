import '../repositories/profile_repository.dart';

class UpdateAccountPrivacyUseCase {
  final ProfileRepository repository;

  UpdateAccountPrivacyUseCase({
    required this.repository,
  });

  Future<bool> call({
    required bool isPrivate,
  }) {
    return repository.updateAccountPrivacy(isPrivate: isPrivate);
  }
}