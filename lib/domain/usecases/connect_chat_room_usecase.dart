import '../repositories/chat_repository.dart';

class ConnectChatRoomUsecase {
  final ChatRepository repository;
  ConnectChatRoomUsecase(this.repository);

  Future<void> call(String roomUuid) => repository.connectChatRoom(roomUuid: roomUuid);
}