import '../entities/notification_entity.dart';
import '../repositories/notification_repository.dart';

class GetUnreadNotificationsUseCase {
  final NotificationRepository repository;

  GetUnreadNotificationsUseCase(this.repository);

  Future<List<NotificationEntity>> call() {
    return repository.getUnreadNotifications();
  }
}