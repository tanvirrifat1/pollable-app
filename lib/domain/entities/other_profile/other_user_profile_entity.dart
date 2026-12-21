class OtherUserProfileEntity {
  final int id;
  final String username;
  final String name;
  final String phone;
  final String email;
  final String dateOfBirth;
  final String gender;
  final String ethnicity;
  final String image;
  final String fullImage;
  final String biodata;
  final bool isPrivate;
  final bool isPremium;
  final bool isVerified;
  final int pollCount;
  final int followerCount;
  final int followingCount;
  final bool profileComplete;
  final bool isMe;
  final bool isFollowing;
  final bool followsMe;

  const OtherUserProfileEntity({
    required this.id,
    required this.username,
    required this.name,
    required this.phone,
    required this.email,
    required this.dateOfBirth,
    required this.gender,
    required this.ethnicity,
    required this.image,
    required this.fullImage,
    required this.biodata,
    required this.isPrivate,
    required this.isPremium,
    required this.isVerified,
    required this.pollCount,
    required this.followerCount,
    required this.followingCount,
    required this.profileComplete,
    required this.isMe,
    required this.isFollowing,
    required this.followsMe,
  });

  OtherUserProfileEntity copyWith({
    int? id,
    String? username,
    String? name,
    String? phone,
    String? email,
    String? dateOfBirth,
    String? gender,
    String? ethnicity,
    String? image,
    String? fullImage,
    String? biodata,
    bool? isPrivate,
    bool? isPremium,
    bool? isVerified,
    int? pollCount,
    int? followerCount,
    int? followingCount,
    bool? profileComplete,
    bool? isMe,
    bool? isFollowing,
    bool? followsMe,
  }) {
    return OtherUserProfileEntity(
      id: id ?? this.id,
      username: username ?? this.username,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      ethnicity: ethnicity ?? this.ethnicity,
      image: image ?? this.image,
      fullImage: fullImage ?? this.fullImage,
      biodata: biodata ?? this.biodata,
      isPrivate: isPrivate ?? this.isPrivate,
      isPremium: isPremium ?? this.isPremium,
      isVerified: isVerified ?? this.isVerified,
      pollCount: pollCount ?? this.pollCount,
      followerCount: followerCount ?? this.followerCount,
      followingCount: followingCount ?? this.followingCount,
      profileComplete: profileComplete ?? this.profileComplete,
      isMe: isMe ?? this.isMe,
      isFollowing: isFollowing ?? this.isFollowing,
      followsMe: followsMe ?? this.followsMe,
    );
  }
}