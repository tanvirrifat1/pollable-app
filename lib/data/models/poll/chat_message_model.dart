import '../../../domain/entities/chat_message_entity.dart';
import 'chat_user_model.dart';

class ChatReplyPreviewModel extends ChatReplyPreviewEntity {
  const ChatReplyPreviewModel({
    required super.id,
    required super.content,
    required super.sender,
  });

  factory ChatReplyPreviewModel.fromJson(Map<String, dynamic> json) {
    return ChatReplyPreviewModel(
      id: json['id'] ?? 0,
      content: json['content'] ?? '',
      sender: json['sender'] ?? '',
    );
  }
}

class ChatMessageModel extends ChatMessageEntity {
  const ChatMessageModel({
    required super.id,
    required super.chatRoomUuid,
    required super.sender,
    required super.senderInfo,
    required super.receiverInfo,
    required super.messageType,
    required super.content,
    required super.image,
    required super.fullImage,
    required super.replyTo,
    required super.replyToData,
    required super.createdAt,
    required super.isDeleted,
    required super.isBlocked,
    required super.unblockButton,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    return ChatMessageModel(
      id: json['id'] ?? 0,
      chatRoomUuid: json['chat_room_uuid'] ?? '',
      sender: json['sender'] ?? 0,
      senderInfo: ChatUserModel.fromJson(json['sender_info'] ?? {}),
      receiverInfo: json['receiver_info'] != null
          ? ChatUserModel.fromJson(json['receiver_info'])
          : null,
      messageType: json['message_type'] ?? 'text',
      content: json['content'] ?? '',
      image: json['image'],
      fullImage: json['full_image'],
      replyTo: json['reply_to'],
      replyToData: json['reply_to_data'] != null
          ? ChatReplyPreviewModel.fromJson(json['reply_to_data'])
          : null,
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      isDeleted: json['is_deleted'] ?? false,
      isBlocked: json['is_blocked'] ?? false,
      unblockButton: json['unblock_button'] ?? false,
    );
  }
}