import '../entities/notification_counts_entity.dart';
import '../entities/notification_entity.dart';

abstract class NotificationRepository {
  Future<void> connect();

  Future<List<NotificationEntity>> getUnreadNotifications();

  Future<List<NotificationEntity>> getLatestNotifications({
    int limit = 20,
  });

  Future<NotificationCountsEntity> markAsRead(int notificationId);

  Future<bool> deleteNotification(int notificationId);

  Future<int> getUnreadNotificationCount();

  Stream<NotificationEntity> watchNewNotifications();

  Stream<NotificationCountsEntity> watchNotificationCounts();

  Stream<int> watchReadNotificationIds();

  void disconnect();
}