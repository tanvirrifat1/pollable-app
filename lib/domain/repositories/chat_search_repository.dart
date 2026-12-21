import '../entities/chat_message_entity.dart';

abstract class ChatSearchRepository {
  Future<List<ChatMessageEntity>> searchMessages(String query);
}