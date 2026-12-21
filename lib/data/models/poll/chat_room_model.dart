import '../../../domain/entities/chat_room_entity.dart';
import 'chat_message_model.dart';
import 'chat_user_model.dart';

class ChatMemberModel extends ChatMemberEntity {
  const ChatMemberModel({
    required super.id,
    required super.user,
    required super.userData,
    required super.isAdmin,
    required super.isActive,
    required super.joinedAt,
    required super.lastSeen,
  });

  factory ChatMemberModel.fromJson(Map<String, dynamic> json) {
    return ChatMemberModel(
      id: json['id'] ?? 0,
      user: json['user'] ?? 0,
      userData: ChatUserModel.fromJson(json['user_data'] ?? {}),
      isAdmin: json['is_admin'] ?? false,
      isActive: json['is_active'] ?? false,
      joinedAt: DateTime.tryParse(json['joined_at'] ?? '') ?? DateTime.now(),
      lastSeen: json['last_seen'] != null ? DateTime.tryParse(json['last_seen']) : null,
    );
  }
}

class ChatReadInfoModel extends ChatReadInfoEntity {
  const ChatReadInfoModel({
    required super.unreadCount,
    required super.status,
  });

  factory ChatReadInfoModel.fromJson(Map<String, dynamic> json) {
    return ChatReadInfoModel(
      unreadCount: json['unread_count'] ?? 0,
      status: json['status'] ?? 'sent',
    );
  }
}

class ChatRoomModel extends ChatRoomEntity {
  const ChatRoomModel({
    required super.id,
    required super.roomUuid,
    required super.createdBy,
    required super.creatorUsername,
    required super.creatorName,
    required super.isGroup,
    required super.image,
    required super.fullImage,
    required super.createdAt,
    required super.members,
    required super.lastMessage,
    required super.readInfo,
  });

  factory ChatRoomModel.fromJson(Map<String, dynamic> json) {
    return ChatRoomModel(
      id: json['id'] ?? 0,
      roomUuid: json['room_uuid'] ?? '',
      createdBy: json['created_by'] ?? 0,
      creatorUsername: json['creator_username'] ?? '',
      creatorName: json['creator_name'] ?? '',
      isGroup: json['is_group'] ?? false,
      image: json['image'],
      fullImage: json['full_image'],
      createdAt: DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      members: (json['members'] as List<dynamic>? ?? [])
          .map((e) => ChatMemberModel.fromJson(e))
          .toList(),
      lastMessage: json['last_message'] != null
          ? ChatMessageModel.fromJson(json['last_message'])
          : null,
      readInfo: ChatReadInfoModel.fromJson(json['read_info'] ?? {}),
    );
  }
}