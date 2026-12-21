import '../entities/notification_counts_entity.dart';
import '../repositories/notification_repository.dart';

class MarkNotificationAsReadUseCase {
  final NotificationRepository repository;

  MarkNotificationAsReadUseCase(this.repository);

  Future<NotificationCountsEntity> call(int notificationId) {
    return repository.markAsRead(notificationId);
  }
}