import 'package:get/get.dart';

import '../../../data/providers/chat_block_provider.dart';
import '../../../data/providers/chat_delete_provider.dart';
import '../../../data/providers/chat_search_provider.dart';
import '../../../data/providers/message_request_action_provider.dart';
import '../../../data/providers/message_request_provider.dart';
import '../../../data/providers/message_request_send_provider.dart';
import '../../../data/providers/profile_provider.dart';
import '../../../data/repositories/chat_repository_impl.dart';
import '../../../data/repositories/chat_search_repository_impl.dart';
import '../../../domain/repositories/chat_repository.dart';
import '../../../domain/repositories/chat_search_repository.dart';
import '../../../domain/usecases/connect_chat_list_usecase.dart';
import '../../../domain/usecases/connect_chat_room_usecase.dart';
import '../../../domain/usecases/delete_chat_message_usecase.dart';
import '../../../domain/usecases/search_chat_messages_usecase.dart';
import '../../../domain/usecases/send_chat_message_usecase.dart';
import '../../../services/chat_websocket_service.dart';
import '../../../services/message_request_websocket_service.dart';
import '../../../services/secure_storage_service.dart';
import '../controller/message_controller.dart';

class MessageBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<SecureStorageService>()) {
      Get.put(SecureStorageService(), permanent: true);
    }

    if (!Get.isRegistered<ProfileProvider>()) {
      Get.put(
        ProfileProvider(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
        permanent: true,
      );
    }

    if (!Get.isRegistered<MessageRequestProvider>()) {
      Get.put(
        MessageRequestProvider(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
        permanent: true,
      );
    }

    if (!Get.isRegistered<ChatWebSocketService>()) {
      Get.lazyPut<ChatWebSocketService>(
            () => ChatWebSocketService(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<MessageRequestWebSocketService>()) {
      Get.lazyPut<MessageRequestWebSocketService>(
            () => MessageRequestWebSocketService(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<ChatRepository>()) {
      Get.lazyPut<ChatRepository>(
            () => ChatRepositoryImpl(Get.find<ChatWebSocketService>()),
        fenix: true,
      );
    }

    if (!Get.isRegistered<ConnectChatListUsecase>()) {
      Get.lazyPut<ConnectChatListUsecase>(
            () => ConnectChatListUsecase(Get.find<ChatRepository>()),
        fenix: true,
      );
    }

    if (!Get.isRegistered<ConnectChatRoomUsecase>()) {
      Get.lazyPut<ConnectChatRoomUsecase>(
            () => ConnectChatRoomUsecase(Get.find<ChatRepository>()),
        fenix: true,
      );
    }

    if (!Get.isRegistered<SendChatMessageUsecase>()) {
      Get.lazyPut<SendChatMessageUsecase>(
            () => SendChatMessageUsecase(Get.find<ChatRepository>()),
        fenix: true,
      );
    }

    if (!Get.isRegistered<ChatSearchProvider>()) {
      Get.put(
        ChatSearchProvider(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
        permanent: true,
      );
    }

    if (!Get.isRegistered<ChatSearchRepository>()) {
      Get.lazyPut<ChatSearchRepository>(
            () => ChatSearchRepositoryImpl(Get.find<ChatSearchProvider>()),
        fenix: true,
      );
    }

    if (!Get.isRegistered<SearchChatMessagesUsecase>()) {
      Get.lazyPut<SearchChatMessagesUsecase>(
            () => SearchChatMessagesUsecase(Get.find<ChatSearchRepository>()),
        fenix: true,
      );
    }

    if (!Get.isRegistered<ChatBlockProvider>()) {
      Get.put(
        ChatBlockProvider(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
        permanent: true,
      );
    }

    if (!Get.isRegistered<DeleteChatMessageUsecase>()) {
      Get.lazyPut<DeleteChatMessageUsecase>(
            () => DeleteChatMessageUsecase(Get.find<ChatRepository>()),
        fenix: true,
      );
    }

    if (!Get.isRegistered<ChatDeleteProvider>()) {
      Get.put(
        ChatDeleteProvider(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
        permanent: true,
      );
    }

    if (!Get.isRegistered<MessageRequestSendProvider>()) {
      Get.put(
        MessageRequestSendProvider(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
        permanent: true,
      );
    }

    if (!Get.isRegistered<MessageRequestActionProvider>()) {
      Get.put(
        MessageRequestActionProvider(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
        permanent: true,
      );
    }

    if (!Get.isRegistered<MessageController>()) {
      Get.lazyPut<MessageController>(
            () => MessageController(
          connectChatListUsecase: Get.find<ConnectChatListUsecase>(),
          connectChatRoomUsecase: Get.find<ConnectChatRoomUsecase>(),
          sendChatMessageUsecase: Get.find<SendChatMessageUsecase>(),
          chatRepository: Get.find<ChatRepository>(),
          profileProvider: Get.find<ProfileProvider>(),
          messageRequestWebSocketService: Get.find<MessageRequestWebSocketService>(),
          messageRequestProvider: Get.find<MessageRequestProvider>(),
          chatWebSocketService: Get.find<ChatWebSocketService>(),
          searchChatMessagesUsecase: Get.find<SearchChatMessagesUsecase>(),
          chatBlockProvider: Get.find<ChatBlockProvider>(),
          deleteChatMessageUsecase: Get.find<DeleteChatMessageUsecase>(),
          chatDeleteProvider: Get.find<ChatDeleteProvider>(),
          messageRequestSendProvider: Get.find<MessageRequestSendProvider>(),
          messageRequestActionProvider: Get.find<MessageRequestActionProvider>(),
        ),
        fenix: true,
      );
    }
  }
}