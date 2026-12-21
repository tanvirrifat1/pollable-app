import '../repositories/chat_repository.dart';

class SendChatMessageUsecase {
  final ChatRepository repository;
  SendChatMessageUsecase(this.repository);

  Future<void> call({
    required String roomUuid,
    required String content,
    String messageType = 'text',
    String? image,
    int? replyTo,
  }) {
    return repository.sendMessage(
      roomUuid: roomUuid,
      content: content,
      messageType: messageType,
      image: image,
      replyTo: replyTo,
    );
  }
}