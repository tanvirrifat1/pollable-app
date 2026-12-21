import '../entities/notification_entity.dart';
import '../repositories/notification_repository.dart';

class GetLatestNotificationsUseCase {
  final NotificationRepository repository;

  GetLatestNotificationsUseCase(this.repository);

  Future<List<NotificationEntity>> call({int limit = 20}) {
    return repository.getLatestNotifications(limit: limit);
  }
}