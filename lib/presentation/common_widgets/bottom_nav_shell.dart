import 'package:davebarzz/config/theme_manager.dart';
import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/presentation/common_widgets/custom_bottom_navigation_bar.dart';
import 'package:davebarzz/presentation/common_widgets/poll_sync_controller.dart';
import 'package:davebarzz/presentation/home/home.dart';
import 'package:flutter/material.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';

import '../../data/providers/ads_provider.dart';
import '../../data/providers/notification_provider.dart';
import '../../data/providers/profile_provider.dart';
import '../../data/repositories/ads_repository_impl.dart';
import '../../data/repositories/notification_repository_impl.dart';
import '../../data/repositories/profile_repository_impl.dart';
import '../../domain/repositories/ads_repository.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../domain/repositories/profile_repository.dart';
import '../../domain/usecases/connect_notifications_usecase.dart';
import '../../domain/usecases/delete_notification_usecase.dart';
import '../../domain/usecases/delete_profile_usecase.dart';
import '../../domain/usecases/get_ads_usecase.dart';
import '../../domain/usecases/get_latest_notifications_usecase.dart';
import '../../domain/usecases/get_notification_settings_usecase.dart';
import '../../domain/usecases/get_profile_usecase.dart';
import '../../domain/usecases/get_unread_notification_count_usecase.dart';
import '../../domain/usecases/mark_notification_as_read_usecase.dart';
import '../../domain/usecases/record_ad_response_usecase.dart';
import '../../domain/usecases/register_device_token_usecase.dart';
import '../../domain/usecases/update_account_privacy_usecase.dart';
import '../../domain/usecases/update_notification_settings_usecase.dart';
import '../../domain/usecases/update_profile_usecase.dart';
import '../../services/notification_websocket_service.dart';
import '../../services/push_notification_service.dart';
import '../../services/secure_storage_service.dart';
import '../create_poll/create_poll_options_screen.dart';
import '../home/controller/notification_navigation_controller.dart';
import '../home/controller/notifications_controller.dart';
import '../message_screen/message_screen.dart';
import '../profile_section/controller/profile_controller.dart';
import '../profile_section/profile_screen.dart';
import '../search/search_screen.dart';
import 'bottom_nav_controller.dart';

class BottomNavShell extends StatefulWidget {
  const BottomNavShell({super.key});

  @override
  State<BottomNavShell> createState() => _BottomNavShellState();
}

class _BottomNavShellState extends State<BottomNavShell> {
  final BottomNavController navController = Get.put(BottomNavController());

  Future<bool> _onWillPop() async {
    if (navController.selectedIndex.value != 0) {
      navController.changeIndex(0);
      return false;
    }
    return true;
  }

  void _onNavTap(int index) {
    navController.changeIndex(index);
  }

  void _onFabTap() {
    navController.changeIndex(2);
  }

  void _initProfileDependencies() {
    if (!Get.isRegistered<SecureStorageService>()) {
      Get.lazyPut<SecureStorageService>(() => SecureStorageService(), fenix: true);
    }

    if (!Get.isRegistered<ProfileProvider>()) {
      Get.lazyPut<ProfileProvider>(
            () => ProfileProvider(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<ProfileRepository>()) {
      Get.lazyPut<ProfileRepository>(
            () => ProfileRepositoryImpl(
          profileProvider: Get.find<ProfileProvider>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<GetProfileUseCase>()) {
      Get.lazyPut<GetProfileUseCase>(
            () => GetProfileUseCase(repository: Get.find<ProfileRepository>()),
        fenix: true,
      );
    }

    if (!Get.isRegistered<UpdateProfileUseCase>()) {
      Get.lazyPut<UpdateProfileUseCase>(
            () => UpdateProfileUseCase(repository: Get.find<ProfileRepository>()),
        fenix: true,
      );
    }

    if (!Get.isRegistered<DeleteProfileUseCase>()) {
      Get.lazyPut<DeleteProfileUseCase>(
            () => DeleteProfileUseCase(repository: Get.find<ProfileRepository>()),
        fenix: true,
      );
    }

    if (!Get.isRegistered<UpdateAccountPrivacyUseCase>()) {
      Get.lazyPut<UpdateAccountPrivacyUseCase>(
            () => UpdateAccountPrivacyUseCase(repository: Get.find<ProfileRepository>()),
        fenix: true,
      );
    }

    if (!Get.isRegistered<GetNotificationSettingsUseCase>()) {
      Get.lazyPut<GetNotificationSettingsUseCase>(
            () => GetNotificationSettingsUseCase(repository: Get.find<ProfileRepository>()),
        fenix: true,
      );
    }

    if (!Get.isRegistered<UpdateNotificationSettingsUseCase>()) {
      Get.lazyPut<UpdateNotificationSettingsUseCase>(
            () => UpdateNotificationSettingsUseCase(repository: Get.find<ProfileRepository>()),
        fenix: true,
      );
    }

    if (!Get.isRegistered<ProfileController>()) {
      Get.lazyPut<ProfileController>(
            () => ProfileController(
          getProfileUseCase: Get.find<GetProfileUseCase>(),
          updateProfileUseCase: Get.find<UpdateProfileUseCase>(),
          deleteProfileUseCase: Get.find<DeleteProfileUseCase>(),
          updateAccountPrivacyUseCase: Get.find<UpdateAccountPrivacyUseCase>(),
          getNotificationSettingsUseCase: Get.find<GetNotificationSettingsUseCase>(),
          updateNotificationSettingsUseCase: Get.find<UpdateNotificationSettingsUseCase>(),
        ),
        fenix: true,
      );
    }
  }

  void _initNotificationDependencies() {
    if (!Get.isRegistered<SecureStorageService>()) {
      Get.lazyPut<SecureStorageService>(() => SecureStorageService(), fenix: true);
    }

    if (!Get.isRegistered<NotificationWebSocketService>()) {
      Get.lazyPut<NotificationWebSocketService>(
            () => NotificationWebSocketService(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<NotificationProvider>()) {
      Get.lazyPut<NotificationProvider>(
            () => NotificationProvider(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<NotificationRepository>()) {
      Get.lazyPut<NotificationRepository>(
            () => NotificationRepositoryImpl(
          notificationWebSocketService: Get.find<NotificationWebSocketService>(),
          notificationProvider: Get.find<NotificationProvider>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<DeleteNotificationUseCase>()) {
      Get.lazyPut<DeleteNotificationUseCase>(
            () => DeleteNotificationUseCase(
          Get.find<NotificationRepository>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<GetUnreadNotificationCountUseCase>()) {
      Get.lazyPut<GetUnreadNotificationCountUseCase>(
            () => GetUnreadNotificationCountUseCase(
          Get.find<NotificationRepository>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<ConnectNotificationsUseCase>()) {
      Get.lazyPut<ConnectNotificationsUseCase>(
            () => ConnectNotificationsUseCase(
          Get.find<NotificationRepository>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<GetLatestNotificationsUseCase>()) {
      Get.lazyPut<GetLatestNotificationsUseCase>(
            () => GetLatestNotificationsUseCase(
          Get.find<NotificationRepository>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<MarkNotificationAsReadUseCase>()) {
      Get.lazyPut<MarkNotificationAsReadUseCase>(
            () => MarkNotificationAsReadUseCase(
          Get.find<NotificationRepository>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<RegisterDeviceTokenUseCase>()) {
      Get.lazyPut<RegisterDeviceTokenUseCase>(
            () => RegisterDeviceTokenUseCase(
          repository: Get.find(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<NotificationsController>()) {
      Get.lazyPut<NotificationsController>(
            () => NotificationsController(
          connectNotificationsUseCase: Get.find<ConnectNotificationsUseCase>(),
          getLatestNotificationsUseCase: Get.find<GetLatestNotificationsUseCase>(),
          markNotificationAsReadUseCase: Get.find<MarkNotificationAsReadUseCase>(),
          deleteNotificationUseCase: Get.find<DeleteNotificationUseCase>(),
          getUnreadNotificationCountUseCase: Get.find<GetUnreadNotificationCountUseCase>(),
          notificationRepository: Get.find<NotificationRepository>(),
        ),
        fenix: true,
      );
    }
  }

  void _initAdsDependencies() {
    if (!Get.isRegistered<SecureStorageService>()) {
      Get.lazyPut<SecureStorageService>(() => SecureStorageService(), fenix: true);
    }

    if (!Get.isRegistered<AdsProvider>()) {
      Get.lazyPut<AdsProvider>(
            () => AdsProvider(
          secureStorageService: Get.find<SecureStorageService>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<AdsRepository>()) {
      Get.lazyPut<AdsRepository>(
            () => AdsRepositoryImpl(
          adsProvider: Get.find<AdsProvider>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<GetAdsUseCase>()) {
      Get.lazyPut<GetAdsUseCase>(
            () => GetAdsUseCase(
          Get.find<AdsRepository>(),
        ),
        fenix: true,
      );
    }

    if (!Get.isRegistered<RecordAdResponseUseCase>()) {
      Get.lazyPut<RecordAdResponseUseCase>(
            () => RecordAdResponseUseCase(
          Get.find<AdsRepository>(),
        ),
        fenix: true,
      );
    }
  }

  @override
  void initState() {
    super.initState();

    _initProfileDependencies();
    _initNotificationDependencies();
    _initAdsDependencies();

    // Logged in: use the theme saved on the account.
    ThemeManager.getInstance().syncFromServer();

    if (!Get.isRegistered<PollSyncController>()) {
      Get.put(PollSyncController(), permanent: true);
    }

    if (!Get.isRegistered<NotificationNavigationController>()) {
      Get.put(NotificationNavigationController(), permanent: true);
    }

    final pushService = PushNotificationService();

    pushService.onTokenRefresh.listen((newToken) async {
      print("🔄 Token refreshed: $newToken");

      final deviceType = pushService.getDeviceType();
      final deviceName = await pushService.getDeviceName();

      final registerUseCase = Get.find<RegisterDeviceTokenUseCase>();

      await registerUseCase(
        token: newToken,
        deviceType: deviceType,
        deviceName: deviceName,
      );
    });
  }

  Widget _buildScreen(int index) {
    final refreshKey = navController.refreshKeyFor(index);

    switch (index) {
      case 0:
        return HomeScreen(
          key: ValueKey('home_$refreshKey'),
        );

      case 1:
        return SearchScreen(
          key: ValueKey('search_$refreshKey'),
        );

      case 2:
        return CreatePollOptionsScreen(
          key: ValueKey('create_poll_$refreshKey'),
        );

      case 3:
        return MessageScreen(
          key: ValueKey('message_$refreshKey'),
        );

      case 4:
        return ProfileScreen(
          key: ValueKey('profile_$refreshKey'),
        );

      default:
        return HomeScreen(
          key: ValueKey('home_$refreshKey'),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: navController.selectedIndex.value == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && navController.selectedIndex.value != 0) {
          navController.changeIndex(0);
        }
      },
      child: Obx(
            () => Scaffold(
              body: IndexedStack(
                index: navController.selectedIndex.value,
                children: List.generate(
                  5,
                      (index) => _buildScreen(index),
                ),
              ),
          floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
          floatingActionButton: Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [gradientBlue, gradientPurple],
              ),
            ),
            child: FloatingActionButton(
              onPressed: _onFabTap,
              backgroundColor: Colors.transparent,
              elevation: 0,
              shape: const CircleBorder(),
              child: const Icon(
                Icons.add,
                size: 30,
                color: Colors.white,
              ),
            ),
          ),
          bottomNavigationBar: CustomBottomNavigationBar(
            selectedIndex: navController.selectedIndex.value,
            onTap: _onNavTap,
          ),
        ),
      ),
    );
  }
}