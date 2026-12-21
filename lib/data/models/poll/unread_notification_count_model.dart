import '../../../domain/entities/unread_notification_count_entity.dart';

class UnreadNotificationCountModel extends UnreadNotificationCountEntity {
  const UnreadNotificationCountModel({
    required super.unreadCount,
  });

  factory UnreadNotificationCountModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? {};

    return UnreadNotificationCountModel(
      unreadCount: data['unread_count'] ?? 0,
    );
  }
}