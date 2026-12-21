import '../../../domain/entities/social/recent_activity_entity.dart';

class RecentActivityModel extends RecentActivityEntity {
  const RecentActivityModel({
    required super.id,
    required super.type,
    required super.content,
    required super.createdAt,
    required super.isDeleted,
    super.pollTitle,
    super.pollImage,
    super.fromUserName,
    super.fromUserImage,
    super.actorId,
    super.receiverUsername,
  });

  factory RecentActivityModel.fromJson(Map<String, dynamic> json) {
    final pollInfo = json['poll_info'] as Map<String, dynamic>?;
    final fromUser = json['from_user'] as Map<String, dynamic>?;
    final receiverData = json['receiver_data'] as Map<String, dynamic>?;

    return RecentActivityModel(
      id: json['id'] ?? 0,
      type: (json['type'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      createdAt: DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
      isDeleted: json['is_deleted'] == true,
      pollTitle: pollInfo?['title']?.toString(),
      pollImage: pollInfo?['image']?.toString(),
      fromUserName: fromUser?['name']?.toString(),
      fromUserImage: fromUser?['full_image']?.toString(),
      actorId: json['actor'] as int?,
      receiverUsername: receiverData?['username']?.toString(),
    );
  }

  static List<RecentActivityEntity> listFromJson(List<dynamic> jsonList) {
    return jsonList
        .whereType<Map<String, dynamic>>()
        .map(RecentActivityModel.fromJson)
        .toList();
  }
}