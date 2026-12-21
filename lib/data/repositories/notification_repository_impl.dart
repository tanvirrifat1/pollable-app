import '../../domain/entities/notification_counts_entity.dart';
import '../../domain/entities/notification_entity.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../services/notification_websocket_service.dart';
import '../models/poll/notification_counts_model.dart';
import '../models/poll/notification_model.dart';
import '../providers/notification_provider.dart';

class NotificationRepositoryImpl implements NotificationRepository {
  final NotificationWebSocketService notificationWebSocketService;
  final NotificationProvider notificationProvider;

  NotificationRepositoryImpl({
    required this.notificationWebSocketService,
    required this.notificationProvider,
  });

  @override
  Future<void> connect() async {
    await notificationWebSocketService.connect();

    await notificationWebSocketService.stream.firstWhere(
          (event) => event['type'] == 'connection_established',
    );
  }

  @override
  Future<List<NotificationEntity>> getUnreadNotifications() async {
    notificationWebSocketService.send({
      'action': 'get_unread',
    });

    final response = await notificationWebSocketService.stream.firstWhere(
          (event) => event['type'] == 'unread_notifications',
    );

    final data = response['data'] as List<dynamic>? ?? [];
    return NotificationModel.listFromJson(data);
  }

  @override
  Future<List<NotificationEntity>> getLatestNotifications({
    int limit = 20,
  }) async {
    notificationWebSocketService.send({
      'action': 'get_latest',
      'limit': limit,
    });

    final response = await notificationWebSocketService.stream.firstWhere(
          (event) => event['type'] == 'latest_notifications',
    );

    final data = response['data'] as List<dynamic>? ?? [];
    return NotificationModel.listFromJson(data);
  }

  @override
  Future<NotificationCountsEntity> markAsRead(int notificationId) async {
    notificationWebSocketService.send({
      'action': 'mark_as_read',
      'notification_id': notificationId.toString(),
    });

    final response = await notificationWebSocketService.stream.firstWhere(
          (event) =>
      event['type'] == 'notification_marked_read' &&
          event['notification_id'].toString() == notificationId.toString(),
    );

    return NotificationCountsModel.fromJson(response);
  }

  @override
  Future<bool> deleteNotification(int notificationId) {
    return notificationProvider.deleteNotification(notificationId);
  }

  @override
  Future<int> getUnreadNotificationCount() {
    return notificationProvider.getUnreadNotificationCount();
  }

  @override
  Stream<NotificationEntity> watchNewNotifications() {
    return notificationWebSocketService.stream
        .where(
          (event) =>
      event['type'] == 'new_notification' &&
          event['data'] is Map,
    )
        .map(
          (event) => NotificationModel.fromJson(
        Map<String, dynamic>.from(event['data'] as Map),
      ),
    );
  }

  @override
  Stream<NotificationCountsEntity> watchNotificationCounts() {
    return notificationWebSocketService.stream
        .where(
          (event) =>
      event['notification_count'] is Map ||
          event['message_count'] is Map,
    )
        .map(NotificationCountsModel.fromJson);
  }

  @override
  Stream<int> watchReadNotificationIds() {
    return notificationWebSocketService.stream
        .where(
          (event) =>
      event['type'] == 'notification_marked_read' &&
          event['notification_id'] != null,
    )
        .map(
          (event) => int.tryParse(event['notification_id'].toString()) ?? 0,
    )
        .where((id) => id > 0);
  }

  @override
  void disconnect() {
    notificationWebSocketService.disconnect();
  }
}