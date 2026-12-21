class ProfileResponseModel {
  final bool success;
  final String message;
  final ProfileDataModel data;

  ProfileResponseModel({
    required this.success,
    required this.message,
    required this.data,
  });

  factory ProfileResponseModel.fromJson(Map<String, dynamic> json) {
    return ProfileResponseModel(
      success: json['success'] == true,
      message: (json['message'] ?? '').toString(),
      data: ProfileDataModel.fromJson(
        json['data'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}

class ProfileDataModel {
  final int id;
  final String username;
  final String name;
  final String phone;
  final String email;
  final String dateOfBirth;
  final String gender;
  final String ethnicity;
  final String image;
  final String biodata;
  final bool isPrivate;
  final bool isPremium;
  final bool isVerified;
  // Totals from the server; the follower/following lists are paginated.
  final int? pollCount;
  final int? followerCount;
  final int? followingCount;

  ProfileDataModel({
    required this.id,
    required this.username,
    required this.name,
    required this.phone,
    required this.email,
    required this.dateOfBirth,
    required this.gender,
    required this.ethnicity,
    required this.image,
    required this.biodata,
    required this.isPrivate,
    required this.isPremium,
    required this.isVerified,
    this.pollCount,
    this.followerCount,
    this.followingCount,
  });

  factory ProfileDataModel.fromJson(Map<String, dynamic> json) {
    return ProfileDataModel(
      id: _toInt(json['id']),
      username: (json['username'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      dateOfBirth: (json['date_of_birth'] ?? '').toString(),
      gender: (json['gender'] ?? '').toString(),
      ethnicity: (json['ethnicity'] ?? '').toString(),
      image: (json['image'] ?? '').toString(),
      biodata: (json['biodata'] ?? '').toString(),
      isPrivate: json['is_private'] == true,
      isPremium: json['is_premium'] == true,
      isVerified: json['is_verified'] == true,
      pollCount: _toIntOrNull(json['poll_count']),
      followerCount: _toIntOrNull(json['follower_count']),
      followingCount: _toIntOrNull(json['following_count']),
    );
  }

  static int? _toIntOrNull(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}