import '../repositories/profile_repository.dart';

class GetNotificationSettingsUseCase {
  final ProfileRepository repository;

  GetNotificationSettingsUseCase({
    required this.repository,
  });

  Future<bool> call() {
    return repository.getNotificationSettings();
  }
}