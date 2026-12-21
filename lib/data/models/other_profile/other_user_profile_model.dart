import '../../../domain/entities/other_profile/other_user_profile_entity.dart';

class OtherUserProfileModel extends OtherUserProfileEntity {
  const OtherUserProfileModel({
    required super.id,
    required super.username,
    required super.name,
    required super.phone,
    required super.email,
    required super.dateOfBirth,
    required super.gender,
    required super.ethnicity,
    required super.image,
    required super.fullImage,
    required super.biodata,
    required super.isPrivate,
    required super.isPremium,
    required super.isVerified,
    required super.pollCount,
    required super.followerCount,
    required super.followingCount,
    required super.profileComplete,
    required super.isMe,
    required super.isFollowing,
    required super.followsMe,
  });

  factory OtherUserProfileModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? {};

    return OtherUserProfileModel(
      id: data['id'] ?? 0,
      username: (data['username'] ?? '').toString(),
      name: (data['name'] ?? '').toString(),
      phone: (data['phone'] ?? '').toString(),
      email: (data['email'] ?? '').toString(),
      dateOfBirth: (data['date_of_birth'] ?? '').toString(),
      gender: (data['gender'] ?? '').toString(),
      ethnicity: (data['ethnicity'] ?? '').toString(),
      image: (data['image'] ?? '').toString(),
      fullImage: (data['full_image'] ?? '').toString(),
      biodata: (data['biodata'] ?? '').toString(),
      isPrivate: data['is_private'] == true,
      isPremium: data['is_premium'] == true,
      isVerified: data['is_verified'] == true,
      pollCount: data['poll_count'] ?? 0,
      followerCount: data['follower_count'] ?? 0,
      followingCount: data['following_count'] ?? 0,
      profileComplete: data['profile_complete'] == true,
      isMe: data['is_me'] == true,
      isFollowing: data['is_following'] == true,
      followsMe: (data['is_followed_by_user'] ?? data['is_followed_by_me']) == true,
    );
  }
}