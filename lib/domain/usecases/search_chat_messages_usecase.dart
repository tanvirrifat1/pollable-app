import '../entities/chat_message_entity.dart';
import '../repositories/chat_search_repository.dart';

class SearchChatMessagesUsecase {
  final ChatSearchRepository repository;

  SearchChatMessagesUsecase(this.repository);

  Future<List<ChatMessageEntity>> call(String query) {
    return repository.searchMessages(query);
  }
}