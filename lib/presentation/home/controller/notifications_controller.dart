import 'dart:async';

import 'package:get/get.dart';

import '../../../domain/entities/notification_counts_entity.dart';
import '../../../domain/entities/notification_entity.dart';
import '../../../domain/repositories/notification_repository.dart';
import '../../../domain/usecases/connect_notifications_usecase.dart';
import '../../../domain/usecases/delete_notification_usecase.dart';
import '../../../domain/usecases/get_latest_notifications_usecase.dart';
import '../../../domain/usecases/get_unread_notification_count_usecase.dart';
import '../../../domain/usecases/mark_notification_as_read_usecase.dart';

class NotificationsController extends GetxController {
  final ConnectNotificationsUseCase connectNotificationsUseCase;
  final GetLatestNotificationsUseCase getLatestNotificationsUseCase;
  final MarkNotificationAsReadUseCase markNotificationAsReadUseCase;
  final DeleteNotificationUseCase deleteNotificationUseCase;
  final GetUnreadNotificationCountUseCase getUnreadNotificationCountUseCase;
  final NotificationRepository notificationRepository;

  NotificationsController({
    required this.connectNotificationsUseCase,
    required this.getLatestNotificationsUseCase,
    required this.markNotificationAsReadUseCase,
    required this.deleteNotificationUseCase,
    required this.getUnreadNotificationCountUseCase,
    required this.notificationRepository,
  });

  final RxBool isLoading = false.obs;
  final RxBool isMarkingRead = false.obs;
  final RxBool isDeleting = false.obs;

  final RxList<NotificationEntity> notifications = <NotificationEntity>[].obs;

  final Rx<NotificationCountsEntity> counts =
      NotificationCountsEntity.initial().obs;

  final RxInt unreadCount = 0.obs;
  final RxString errorMessage = ''.obs;

  StreamSubscription<NotificationEntity>? _newNotificationSubscription;
  StreamSubscription<NotificationCountsEntity>? _countsSubscription;
  StreamSubscription<int>? _readNotificationSubscription;

  final Set<int> _deletedNotificationIds = <int>{};

  @override
  void onInit() {
    super.onInit();
    initialize();
  }

  Future<void> initialize() async {
    try {
      isLoading.value = true;
      errorMessage.value = '';

      await connectNotificationsUseCase();

      _startRealtimeListeners();

      await fetchUnreadCount();
      await fetchLatestNotifications();
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  void _startRealtimeListeners() {
    _newNotificationSubscription?.cancel();
    _countsSubscription?.cancel();
    _readNotificationSubscription?.cancel();

    _newNotificationSubscription =
        notificationRepository.watchNewNotifications().listen(
              (notification) {
            _upsertRealtimeNotification(notification);
          },
          onError: (error) {
            errorMessage.value = error.toString();
          },
        );

    _countsSubscription =
        notificationRepository.watchNotificationCounts().listen(
              (updatedCounts) {
            counts.value = updatedCounts;
            unreadCount.value = updatedCounts.unreadNotifications;
          },
          onError: (error) {
            errorMessage.value = error.toString();
          },
        );

    _readNotificationSubscription =
        notificationRepository.watchReadNotificationIds().listen(
              (notificationId) {
            _markNotificationReadLocally(notificationId);
          },
          onError: (error) {
            errorMessage.value = error.toString();
          },
        );
  }

  void _upsertRealtimeNotification(NotificationEntity notification) {
    if (_deletedNotificationIds.contains(notification.id)) return;

    final index = notifications.indexWhere(
          (element) => element.id == notification.id,
    );

    if (index == -1) {
      notifications.insert(0, notification);

      if (!notification.isRead) {
        unreadCount.value = unreadCount.value + 1;
      }
    } else {
      notifications[index] = notification;
    }

    if (notifications.length > 50) {
      notifications.removeRange(50, notifications.length);
    }

    final localUnreadCount = notifications.where((e) => !e.isRead).length;

    counts.value = counts.value.copyWith(
      unreadNotifications: localUnreadCount,
      totalNotifications: notifications.length,
    );

    notifications.refresh();
  }

  void _markNotificationReadLocally(int notificationId) {
    final index = notifications.indexWhere(
          (element) => element.id == notificationId,
    );

    if (index == -1) return;
    if (notifications[index].isRead) return;

    notifications[index] = notifications[index].copyWith(isRead: true);
    notifications.refresh();

    if (unreadCount.value > 0) {
      unreadCount.value = unreadCount.value - 1;
    }

    final localUnreadCount = notifications.where((e) => !e.isRead).length;

    counts.value = counts.value.copyWith(
      unreadNotifications: localUnreadCount,
      totalNotifications: notifications.length,
    );
  }

  Future<void> fetchUnreadCount() async {
    try {
      unreadCount.value = await getUnreadNotificationCountUseCase();
    } catch (e) {
      errorMessage.value = e.toString();
    }
  }

  Future<void> fetchLatestNotifications() async {
    try {
      final result = await getLatestNotificationsUseCase(limit: 50);

      final filteredResult = result
          .where((item) => !_deletedNotificationIds.contains(item.id))
          .toList();

      notifications.assignAll(filteredResult);

      final localUnreadCount = filteredResult.where((e) => !e.isRead).length;

      counts.value = counts.value.copyWith(
        unreadNotifications: localUnreadCount,
        totalNotifications: filteredResult.length,
      );

      await fetchUnreadCount();
    } catch (e) {
      errorMessage.value = e.toString();
    }
  }

  Future<void> markAsRead(NotificationEntity item) async {
    if (item.isRead || isMarkingRead.value) return;

    try {
      isMarkingRead.value = true;

      final index = notifications.indexWhere(
            (element) => element.id == item.id,
      );

      if (index == -1) return;

      notifications[index] = notifications[index].copyWith(isRead: true);
      notifications.refresh();

      if (unreadCount.value > 0) {
        unreadCount.value = unreadCount.value - 1;
      }

      final updatedCounts = await markNotificationAsReadUseCase(item.id);

      counts.value = updatedCounts;
      unreadCount.value = updatedCounts.unreadNotifications;
    } catch (e) {
      final index = notifications.indexWhere(
            (element) => element.id == item.id,
      );

      if (index != -1) {
        notifications[index] = notifications[index].copyWith(isRead: false);
        notifications.refresh();
      }

      await fetchUnreadCount();
      errorMessage.value = e.toString();
    } finally {
      isMarkingRead.value = false;
    }
  }

  Future<bool> deleteNotification(NotificationEntity item) async {
    if (isDeleting.value) return false;

    final index = notifications.indexWhere(
          (element) => element.id == item.id,
    );

    if (index == -1) return false;

    try {
      isDeleting.value = true;

      final removedItem = notifications[index];
      final wasUnread = !removedItem.isRead;

      _deletedNotificationIds.add(item.id);
      notifications.removeAt(index);

      if (wasUnread && unreadCount.value > 0) {
        unreadCount.value = unreadCount.value - 1;
      }

      final success = await deleteNotificationUseCase(item.id);

      if (!success) {
        _deletedNotificationIds.remove(item.id);
        notifications.insert(index, removedItem);
        notifications.refresh();
        await fetchUnreadCount();
        return false;
      }

      final localUnreadCount = notifications.where((e) => !e.isRead).length;

      counts.value = counts.value.copyWith(
        unreadNotifications: localUnreadCount,
        totalNotifications: notifications.length,
      );

      await fetchUnreadCount();
      return true;
    } catch (e) {
      _deletedNotificationIds.remove(item.id);

      if (index <= notifications.length) {
        notifications.insert(index, item);
        notifications.refresh();
      }

      await fetchUnreadCount();
      errorMessage.value = e.toString();
      return false;
    } finally {
      isDeleting.value = false;
    }
  }

  @override
  void onClose() {
    _newNotificationSubscription?.cancel();
    _countsSubscription?.cancel();
    _readNotificationSubscription?.cancel();

    notificationRepository.disconnect();

    super.onClose();
  }
}