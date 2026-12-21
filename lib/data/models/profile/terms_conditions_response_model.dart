import '../../../domain/entities/profile/terms_conditions_entity.dart';

class TermsConditionsResponseModel extends TermsConditionsEntity {
  const TermsConditionsResponseModel({
    required super.id,
    required super.title,
    required super.content,
    required super.createdAt,
    required super.updatedAt,
  });

  factory TermsConditionsResponseModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] ?? {};

    return TermsConditionsResponseModel(
      id: data['id'] ?? 0,
      title: data['title'] ?? '',
      content: data['content'] ?? '',
      createdAt: DateTime.tryParse(data['created_at'] ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(data['updated_at'] ?? '') ?? DateTime.now(),
    );
  }
}