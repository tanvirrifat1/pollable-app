import '../repositories/chat_repository.dart';

class ConnectChatListUsecase {
  final ChatRepository repository;
  ConnectChatListUsecase(this.repository);
  Future<void> call() => repository.connectChatList();
}