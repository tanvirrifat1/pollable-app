import '../../domain/entities/chat_message_entity.dart';
import '../../domain/repositories/chat_search_repository.dart';
import '../providers/chat_search_provider.dart';

class ChatSearchRepositoryImpl implements ChatSearchRepository {
  final ChatSearchProvider provider;

  ChatSearchRepositoryImpl(this.provider);

  @override
  Future<List<ChatMessageEntity>> searchMessages(String query) {
    return provider.searchMessages(query);
  }
}