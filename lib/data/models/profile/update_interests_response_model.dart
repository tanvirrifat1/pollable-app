class UpdateInterestsResponseModel {
  final bool success;
  final String message;
  final List<UserInterestModel> interests;

  UpdateInterestsResponseModel({
    required this.success,
    required this.message,
    required this.interests,
  });

  factory UpdateInterestsResponseModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? {};
    final list = (data['interests'] as List? ?? [])
        .map((e) => UserInterestModel.fromJson(e as Map<String, dynamic>))
        .toList();

    return UpdateInterestsResponseModel(
      success: json['success'] == true,
      message: (json['message'] ?? '').toString(),
      interests: list,
    );
  }
}

class UserInterestModel {
  final int id;
  final int topicId;
  final String topicTitle;

  UserInterestModel({
    required this.id,
    required this.topicId,
    required this.topicTitle,
  });

  factory UserInterestModel.fromJson(Map<String, dynamic> json) {
    return UserInterestModel(
      id: (json['id'] ?? 0) as int,
      topicId: (json['topic_id'] ?? 0) as int,
      topicTitle: (json['topic_title'] ?? '').toString(),
    );
  }
}