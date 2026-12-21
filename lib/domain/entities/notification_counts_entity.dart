class NotificationCountsEntity {
  final int unreadNotifications;
  final int totalNotifications;
  final int unreadMessages;

  const NotificationCountsEntity({
    required this.unreadNotifications,
    required this.totalNotifications,
    required this.unreadMessages,
  });

  factory NotificationCountsEntity.initial() {
    return const NotificationCountsEntity(
      unreadNotifications: 0,
      totalNotifications: 0,
      unreadMessages: 0,
    );
  }

  NotificationCountsEntity copyWith({
    int? unreadNotifications,
    int? totalNotifications,
    int? unreadMessages,
  }) {
    return NotificationCountsEntity(
      unreadNotifications:
      unreadNotifications ?? this.unreadNotifications,
      totalNotifications:
      totalNotifications ?? this.totalNotifications,
      unreadMessages: unreadMessages ?? this.unreadMessages,
    );
  }
}