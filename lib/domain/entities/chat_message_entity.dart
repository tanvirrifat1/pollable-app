import 'chat_user_entity.dart';

class ChatReplyPreviewEntity {
  final int id;
  final String content;
  final String sender;

  const ChatReplyPreviewEntity({
    required this.id,
    required this.content,
    required this.sender,
  });
}

class ChatMessageEntity {
  final int id;
  final String chatRoomUuid;
  final int sender;
  final ChatUserEntity senderInfo;
  final ChatUserEntity? receiverInfo;
  final String messageType;
  final String content;
  final String? image;
  final String? fullImage;
  final int? replyTo;
  final ChatReplyPreviewEntity? replyToData;
  final DateTime createdAt;
  final bool isDeleted;
  final bool isBlocked;
  final bool unblockButton;

  const ChatMessageEntity({
    required this.id,
    required this.chatRoomUuid,
    required this.sender,
    required this.senderInfo,
    required this.receiverInfo,
    required this.messageType,
    required this.content,
    required this.image,
    required this.fullImage,
    required this.replyTo,
    required this.replyToData,
    required this.createdAt,
    required this.isDeleted,
    required this.isBlocked,
    required this.unblockButton,
  });

  bool get hasImage => (fullImage ?? '').trim().isNotEmpty;
  bool get hasText => content.trim().isNotEmpty;
}