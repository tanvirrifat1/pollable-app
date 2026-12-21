import '../../../domain/entities/social/following_entity.dart';

class FollowingModel extends FollowingEntity {
  const FollowingModel({
    required super.id,
    required super.username,
    required super.name,
    required super.phone,
    required super.image,
    required super.followedAt,
    required super.isFollowedByMe,
  });

  factory FollowingModel.fromJson(Map<String, dynamic> json) {
    return FollowingModel(
      id: json['id'] ?? 0,
      username: (json['username'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      image: json['image']?.toString(),
      followedAt: DateTime.tryParse((json['followed_at'] ?? '').toString()) ??
          DateTime.now(),
      isFollowedByMe: json['is_followed_by_me'] == true,
    );
  }

  static List<FollowingEntity> listFromJson(List<dynamic> jsonList) {
    return jsonList
        .whereType<Map<String, dynamic>>()
        .map(FollowingModel.fromJson)
        .toList();
  }
}