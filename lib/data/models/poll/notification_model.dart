import 'dart:convert';

import '../../../domain/entities/notification_entity.dart';

class NotificationModel extends NotificationEntity {
  const NotificationModel({
    required super.id,
    required super.notificationType,
    required super.title,
    required super.body,
    required super.isRead,
    required super.isDeleted,
    required super.createdAt,
    super.pollId,
    super.pollTitle,
    super.pollImage,
    super.fromUserId,
    super.fromUserName,
    super.fromUsername,
    super.fromUserImage,
    super.reportText,
    super.activityContent,
    super.relationshipId,
    super.isFollowRequestNotification,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final activityData = _asMap(json['activity_data']);

    final rootPollInfo = _asMap(json['poll_info']);
    final activityPollInfo = _asMap(activityData['poll_info']);
    final pollInfo = rootPollInfo.isNotEmpty ? rootPollInfo : activityPollInfo;

    final rootFromUser = _asMap(json['from_user']);
    final activityFromUser = _asMap(activityData['from_user']);
    final actorData = _asMap(activityData['actor_data']);

    final fromUser = rootFromUser.isNotEmpty
        ? rootFromUser
        : activityFromUser.isNotEmpty
        ? activityFromUser
        : actorData;

    final activityContent = activityData['content']?.toString() ?? '';

    final notificationType = json['notification_type']?.toString() ?? '';
    final bodyJson = _decodeBodyJson(json['body']);
    final isFollowRequest = notificationType == 'follow_request';

    final followRequestSenderName =
    (bodyJson['sender_name'] ?? bodyJson['sender_username'] ?? 'Someone')
        .toString();

    return NotificationModel(
      id: _toInt(json['id']),
      notificationType: notificationType,

      title: isFollowRequest
          ? '$followRequestSenderName sent you a follow request'
          : json['title']?.toString() ?? '',

      body: isFollowRequest ? '' : json['body']?.toString() ?? '',

      isRead: json['is_read'] == true,
      isDeleted: json['is_deleted'] == true,
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? '') ??
          DateTime.now(),

      pollId: _toNullableInt(pollInfo['id'] ?? activityData['poll']),
      pollTitle: pollInfo['title']?.toString(),
      pollImage: (pollInfo['full_image'] ?? pollInfo['image'])?.toString(),

      fromUserId: isFollowRequest
          ? _toNullableInt(bodyJson['sender_id'])
          : _toNullableInt(fromUser['id']),

      fromUserName: isFollowRequest
          ? bodyJson['sender_name']?.toString()
          : (fromUser['name'] ?? fromUser['username'])?.toString(),

      fromUsername: isFollowRequest
          ? bodyJson['sender_username']?.toString()
          : fromUser['username']?.toString(),

      fromUserImage: (fromUser['full_image'] ?? fromUser['image'])?.toString(),

      activityContent: activityContent,

      reportText: _cleanReportText(
        activityContent.isNotEmpty
            ? activityContent
            : json['body']?.toString() ?? '',
      ),

      relationshipId: isFollowRequest
          ? _toNullableInt(bodyJson['relationship_id'])
          : null,

      isFollowRequestNotification: isFollowRequest,
    );
  }

  static List<NotificationEntity> listFromJson(List<dynamic> data) {
    return data
        .whereType<Map<String, dynamic>>()
        .map(NotificationModel.fromJson)
        .toList();
  }

  static Map<String, dynamic> _decodeBodyJson(dynamic value) {
    try {
      if (value is! String || value.trim().isEmpty) return {};

      final decoded = jsonDecode(value);

      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);

      return {};
    } catch (_) {
      return {};
    }
  }

  static Map<String, dynamic> _asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return {};
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is bool) return value ? 1 : 0;
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static int? _toNullableInt(dynamic value) {
    final result = _toInt(value);
    return result == 0 ? null : result;
  }

  static String _cleanReportText(String value) {
    final text = value.trim();

    if (text.toLowerCase().startsWith('report:')) {
      return text.substring(7).trim();
    }

    if (text.toLowerCase().startsWith('reason:')) {
      return text.substring(7).trim();
    }

    return text;
  }
}