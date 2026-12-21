import '../repositories/chat_repository.dart';

class DeleteChatMessageUsecase {
  final ChatRepository repository;

  DeleteChatMessageUsecase(this.repository);

  Future<void> call({
    required String roomUuid,
    required int messageId,
  }) {
    return repository.deleteMessage(
      roomUuid: roomUuid,
      messageId: messageId,
    );
  }
}