import 'package:get/get.dart';

import '../../../data/providers/notification_provider.dart';
import '../../../data/repositories/notification_repository_impl.dart';
import '../../../domain/repositories/notification_repository.dart';
import '../../../domain/usecases/connect_notifications_usecase.dart';
import '../../../domain/usecases/delete_notification_usecase.dart';
import '../../../domain/usecases/get_latest_notifications_usecase.dart';
import '../../../domain/usecases/get_unread_notification_count_usecase.dart';
import '../../../domain/usecases/mark_notification_as_read_usecase.dart';
import '../../../services/notification_websocket_service.dart';
import '../../../services/secure_storage_service.dart';
import '../controller/notifications_controller.dart';

class HomeBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SecureStorageService>(
          () => SecureStorageService(),
      fenix: true,
    );

    Get.lazyPut<NotificationWebSocketService>(
          () => NotificationWebSocketService(
        secureStorageService: Get.find<SecureStorageService>(),
      ),
      fenix: true,
    );

    Get.lazyPut<NotificationProvider>(
          () => NotificationProvider(
        secureStorageService: Get.find<SecureStorageService>(),
      ),
      fenix: true,
    );

    Get.lazyPut<NotificationRepository>(
          () => NotificationRepositoryImpl(
        notificationWebSocketService: Get.find<NotificationWebSocketService>(),
        notificationProvider: Get.find<NotificationProvider>(),
      ),
      fenix: true,
    );

    Get.lazyPut<ConnectNotificationsUseCase>(
          () => ConnectNotificationsUseCase(
        Get.find<NotificationRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<GetLatestNotificationsUseCase>(
          () => GetLatestNotificationsUseCase(
        Get.find<NotificationRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<MarkNotificationAsReadUseCase>(
          () => MarkNotificationAsReadUseCase(
        Get.find<NotificationRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<DeleteNotificationUseCase>(
          () => DeleteNotificationUseCase(
        Get.find<NotificationRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<GetUnreadNotificationCountUseCase>(
          () => GetUnreadNotificationCountUseCase(
        Get.find<NotificationRepository>(),
      ),
      fenix: true,
    );

    Get.lazyPut<NotificationsController>(
          () => NotificationsController(
        connectNotificationsUseCase: Get.find<ConnectNotificationsUseCase>(),
        getLatestNotificationsUseCase: Get.find<GetLatestNotificationsUseCase>(),
        markNotificationAsReadUseCase: Get.find<MarkNotificationAsReadUseCase>(),
        deleteNotificationUseCase: Get.find<DeleteNotificationUseCase>(),
        getUnreadNotificationCountUseCase:
        Get.find<GetUnreadNotificationCountUseCase>(),
        notificationRepository: Get.find<NotificationRepository>(),
      ),
      fenix: true,
    );
  }
}