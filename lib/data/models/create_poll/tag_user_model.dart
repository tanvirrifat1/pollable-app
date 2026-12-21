import '../../../domain/entities/create_poll/tag_user_entity.dart';

class TagUserModel extends TagUserEntity {
  const TagUserModel({
    required super.id,
    required super.username,
    required super.name,
    required super.phone,
    required super.image,
  });

  factory TagUserModel.fromJson(Map<String, dynamic> json) {
    return TagUserModel(
      id: json['id'] ?? 0,
      username: (json['username'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      image: json['image']?.toString(),
    );
  }
}