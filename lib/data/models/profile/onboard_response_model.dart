class OnboardResponseModel {
  final bool success;
  final String message;
  final OnboardDataModel data;

  OnboardResponseModel({
    required this.success,
    required this.message,
    required this.data,
  });

  factory OnboardResponseModel.fromJson(Map<String, dynamic> json) {
    return OnboardResponseModel(
      success: json['success'] == true,
      message: (json['message'] ?? '').toString(),
      data: OnboardDataModel.fromJson(
        json['data'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}

class OnboardDataModel {
  final String dateOfBirth;
  final String gender;
  final String ethnicity;
  final String image;
  final String biodata;
  final List<dynamic> topics;

  OnboardDataModel({
    required this.dateOfBirth,
    required this.gender,
    required this.ethnicity,
    required this.image,
    required this.biodata,
    required this.topics,
  });

  factory OnboardDataModel.fromJson(Map<String, dynamic> json) {
    return OnboardDataModel(
      dateOfBirth: (json['date_of_birth'] ?? '').toString(),
      gender: (json['gender'] ?? '').toString(),
      ethnicity: (json['ethnicity'] ?? '').toString(),
      image: (json['image'] ?? '').toString(),
      biodata: (json['biodata'] ?? '').toString(),
      topics: (json['topics'] as List?) ?? [],
    );
  }
}