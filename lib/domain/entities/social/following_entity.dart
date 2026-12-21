class FollowingEntity {
  final int id;
  final String username;
  final String name;
  final String phone;
  final String? image;
  final DateTime followedAt;
  final bool isFollowedByMe;

  const FollowingEntity({
    required this.id,
    required this.username,
    required this.name,
    required this.phone,
    required this.image,
    required this.followedAt,
    required this.isFollowedByMe,
  });
}