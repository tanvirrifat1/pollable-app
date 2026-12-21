import '../../../domain/entities/profile/account_privacy_entity.dart';

class UpdatePrivacyResponseModel extends AccountPrivacyEntity {
  final bool success;
  final String message;

  const UpdatePrivacyResponseModel({
    required this.success,
    required this.message,
    required super.isPrivate,
  });

  factory UpdatePrivacyResponseModel.fromJson(Map<String, dynamic> json) {
    return UpdatePrivacyResponseModel(
      success: json['success'] == true,
      message: json['message']?.toString() ?? '',
      isPrivate: json['data']?['is_private'] == true,
    );
  }
}