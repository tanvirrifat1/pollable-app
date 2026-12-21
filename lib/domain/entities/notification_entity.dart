class NotificationEntity {
  final int id;
  final String notificationType;
  final String title;
  final String body;
  final bool isRead;
  final bool isDeleted;
  final DateTime createdAt;

  final int? pollId;
  final String? pollTitle;
  final String? pollImage;

  final int? fromUserId;
  final String? fromUserName;
  final String? fromUsername;
  final String? fromUserImage;

  final String? reportText;
  final String? activityContent;

  final int? relationshipId;
  final bool isFollowRequestNotification;

  const NotificationEntity({
    required this.id,
    required this.notificationType,
    required this.title,
    required this.body,
    required this.isRead,
    required this.isDeleted,
    required this.createdAt,
    this.pollId,
    this.pollTitle,
    this.pollImage,
    this.fromUserId,
    this.fromUserName,
    this.fromUsername,
    this.fromUserImage,
    this.reportText,
    this.activityContent,
    this.relationshipId,
    this.isFollowRequestNotification = false,
  });

  NotificationEntity copyWith({
    int? id,
    String? notificationType,
    String? title,
    String? body,
    bool? isRead,
    bool? isDeleted,
    DateTime? createdAt,
    int? pollId,
    String? pollTitle,
    String? pollImage,
    int? fromUserId,
    String? fromUserName,
    String? fromUsername,
    String? fromUserImage,
    String? reportText,
    String? activityContent,
    int? relationshipId,
    bool? isFollowRequestNotification,
  }) {
    return NotificationEntity(
      id: id ?? this.id,
      notificationType: notificationType ?? this.notificationType,
      title: title ?? this.title,
      body: body ?? this.body,
      isRead: isRead ?? this.isRead,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt ?? this.createdAt,
      pollId: pollId ?? this.pollId,
      pollTitle: pollTitle ?? this.pollTitle,
      pollImage: pollImage ?? this.pollImage,
      fromUserId: fromUserId ?? this.fromUserId,
      fromUserName: fromUserName ?? this.fromUserName,
      fromUsername: fromUsername ?? this.fromUsername,
      fromUserImage: fromUserImage ?? this.fromUserImage,
      reportText: reportText ?? this.reportText,
      activityContent: activityContent ?? this.activityContent,
      relationshipId: relationshipId ?? this.relationshipId,
      isFollowRequestNotification: isFollowRequestNotification ?? this.isFollowRequestNotification,
    );
  }
}