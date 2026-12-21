import '../entities/chat_message_entity.dart';
import '../entities/chat_room_entity.dart';

abstract class ChatRepository {
  Future<void> connectChatList();
  Stream<List<ChatRoomEntity>> get chatRoomsStream;
  Future<void> disconnectChatList();

  Future<void> connectChatRoom({required String roomUuid});
  Stream<List<ChatMessageEntity>> messagesStream(String roomUuid);
  Stream<Map<String, dynamic>> roomMetaStream(String roomUuid);

  Future<void> sendMessage({
    required String roomUuid,
    required String content,
    required String messageType,
    String? image,
    int? replyTo,
  });

  Future<void> deleteMessage({
    required String roomUuid,
    required int messageId,
  });

  Future<void> disconnectChatRoom({required String roomUuid});
}