import '../../../domain/entities/notification_counts_entity.dart';

class NotificationCountsModel extends NotificationCountsEntity {
  const NotificationCountsModel({
    required super.unreadNotifications,
    required super.totalNotifications,
    required super.unreadMessages,
  });

  factory NotificationCountsModel.fromJson(Map<String, dynamic> json) {
    final notificationCount =
        (json['notification_count'] as Map<String, dynamic>?) ?? {};
    final messageCount =
        (json['message_count'] as Map<String, dynamic>?) ?? {};

    return NotificationCountsModel(
      unreadNotifications: notificationCount['unread'] ?? 0,
      totalNotifications: notificationCount['total'] ?? 0,
      unreadMessages: messageCount['unread'] ?? 0,
    );
  }
}