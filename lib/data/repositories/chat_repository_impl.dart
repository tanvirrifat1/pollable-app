import '../../domain/entities/chat_message_entity.dart';
import '../../domain/entities/chat_room_entity.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../services/chat_websocket_service.dart';

class ChatRepositoryImpl implements ChatRepository {
  final ChatWebSocketService service;
  ChatRepositoryImpl(this.service);

  @override
  Stream<List<ChatRoomEntity>> get chatRoomsStream => service.chatListStream;

  @override
  Future<void> connectChatList() => service.connectChatList();

  @override
  Future<void> disconnectChatList() => service.disconnectChatList();

  @override
  Future<void> connectChatRoom({required String roomUuid}) =>
      service.connectRoom(roomUuid);

  @override
  Future<void> disconnectChatRoom({required String roomUuid}) =>
      service.disconnectRoom(roomUuid);

  @override
  Stream<List<ChatMessageEntity>> messagesStream(String roomUuid) =>
      service.messagesStream(roomUuid);

  @override
  Stream<Map<String, dynamic>> roomMetaStream(String roomUuid) =>
      service.roomMetaStream(roomUuid);

  @override
  Future<void> sendMessage({
    required String roomUuid,
    required String content,
    required String messageType,
    String? image,
    int? replyTo,
  }) {
    return service.sendMessage(
      roomUuid: roomUuid,
      content: content,
      messageType: messageType,
      image: image,
      replyTo: replyTo,
    );
  }

  @override
  Future<void> deleteMessage({
    required String roomUuid,
    required int messageId,
  }) {
    return service.deleteMessage(
      roomUuid: roomUuid,
      messageId: messageId,
    );
  }
}