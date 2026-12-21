import '../../../domain/entities/profile/privacy_policy_entity.dart';

class PrivacyPolicyResponseModel extends PrivacyPolicyEntity {
  const PrivacyPolicyResponseModel({
    required super.id,
    required super.title,
    required super.content,
    required super.createdAt,
    required super.updatedAt,
  });

  factory PrivacyPolicyResponseModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? {};

    return PrivacyPolicyResponseModel(
      id: data['id'] ?? 0,
      title: data['title'] ?? '',
      content: data['content'] ?? '',
      createdAt: DateTime.tryParse(data['created_at'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(data['updated_at'] ?? '') ?? DateTime.now(),
    );
  }
}