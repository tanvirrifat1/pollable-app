import '../../../domain/entities/chat_user_entity.dart';

class ChatUserModel extends ChatUserEntity {
  const ChatUserModel({
    required super.id,
    required super.username,
    required super.name,
    super.image,
    super.fullImage,
    super.phone,
    super.isActive,
    super.lastSeen,
  });

  factory ChatUserModel.fromJson(Map<String, dynamic> json, {bool includePresence = false}) {
    return ChatUserModel(
      id: json['id'] ?? 0,
      username: json['username'] ?? '',
      name: json['name'] ?? '',
      phone: json['phone'],
      image: json['image'],
      fullImage: json['full_image'],
      isActive: includePresence ? json['is_active'] : null,
      lastSeen: json['last_seen'] != null ? DateTime.tryParse(json['last_seen']) : null,
    );
  }
}