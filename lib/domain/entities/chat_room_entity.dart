import 'chat_message_entity.dart';
import 'chat_user_entity.dart';

class ChatMemberEntity {
  final int id;
  final int user;
  final ChatUserEntity userData;
  final bool isAdmin;
  final bool isActive;
  final DateTime joinedAt;
  final DateTime? lastSeen;

  const ChatMemberEntity({
    required this.id,
    required this.user,
    required this.userData,
    required this.isAdmin,
    required this.isActive,
    required this.joinedAt,
    required this.lastSeen,
  });
}

class ChatReadInfoEntity {
  final int unreadCount;
  final String status;

  const ChatReadInfoEntity({
    required this.unreadCount,
    required this.status,
  });
}

class ChatRoomEntity {
  final int id;
  final String roomUuid;
  final int createdBy;
  final String creatorUsername;
  final String creatorName;
  final bool isGroup;
  final String? image;
  final String? fullImage;
  final DateTime createdAt;
  final List<ChatMemberEntity> members;
  final ChatMessageEntity? lastMessage;
  final ChatReadInfoEntity readInfo;

  const ChatRoomEntity({
    required this.id,
    required this.roomUuid,
    required this.createdBy,
    required this.creatorUsername,
    required this.creatorName,
    required this.isGroup,
    required this.image,
    required this.fullImage,
    required this.createdAt,
    required this.members,
    required this.lastMessage,
    required this.readInfo,
  });
}