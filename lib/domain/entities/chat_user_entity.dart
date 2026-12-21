class ChatUserEntity {
  final int id;
  final String username;
  final String name;
  final String? image;
  final String? fullImage;
  final String? phone;
  final bool? isActive;
  final DateTime? lastSeen;

  const ChatUserEntity({
    required this.id,
    required this.username,
    required this.name,
    this.image,
    this.fullImage,
    this.phone,
    this.isActive,
    this.lastSeen,
  });
}