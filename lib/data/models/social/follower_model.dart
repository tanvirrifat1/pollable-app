import '../../../domain/entities/social/follower_entity.dart';

class FollowerModel extends FollowerEntity {
  const FollowerModel({
    required super.id,
    required super.username,
    required super.name,
    required super.phone,
    required super.image,
    required super.followedAt,
    required super.isFollowingBack,
  });

  factory FollowerModel.fromJson(Map<String, dynamic> json) {
    return FollowerModel(
      id: json['id'] ?? 0,
      username: (json['username'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      image: (json['image'] ?? '').toString(),
      followedAt: DateTime.tryParse((json['followed_at'] ?? '').toString()) ??
          DateTime.now(),
      isFollowingBack: json['is_following_back'] == true,
    );
  }

  static List<FollowerEntity> listFromJson(List<dynamic> jsonList) {
    return jsonList
        .whereType<Map<String, dynamic>>()
        .map(FollowerModel.fromJson)
        .toList();
  }
}