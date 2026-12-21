import '../repositories/profile_repository.dart';

class UpdateNotificationSettingsUseCase {
  final ProfileRepository repository;

  UpdateNotificationSettingsUseCase({
    required this.repository,
  });

  Future<bool> call({
    required bool notificationOn,
  }) {
    return repository.updateNotificationSettings(
      notificationOn: notificationOn,
    );
  }
}