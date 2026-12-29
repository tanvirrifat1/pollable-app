import 'package:get/get.dart';

import '../presentation/common_widgets/bottom_nav_controller.dart';
import '../presentation/common_widgets/poll_sync_controller.dart';
import '../presentation/create_poll/controller/all_draft_polls_controller.dart';
import '../presentation/create_poll/controller/create_poll_controller.dart';
import '../presentation/create_poll/controller/create_poll_flow_controller.dart';
import '../presentation/home/controller/home_controller.dart';
import '../presentation/home/controller/notification_navigation_controller.dart';
import '../presentation/home/controller/notifications_controller.dart';
import '../presentation/home/controller/shared_poll_controller.dart';
import '../presentation/message_screen/controller/message_controller.dart';
import '../presentation/onboarding/controller/onboarding_controller.dart';
import '../presentation/profile_section/controller/account_privacy_controller.dart';
import '../presentation/profile_section/controller/followers_controller.dart';
import '../presentation/profile_section/controller/following_controller.dart';
import '../presentation/profile_section/controller/my_polls_controller.dart';
import '../presentation/profile_section/controller/profile_controller.dart';
import '../presentation/profile_section/controller/recent_activity_controller.dart';
import '../presentation/profile_section/controller/saved_polls_controller.dart';
import 'chat_websocket_service.dart';
import 'message_request_websocket_service.dart';
import 'notification_websocket_service.dart';

/// Drops everything that belongs to the signed-in account.
///
/// The app runs on a plain MaterialApp, so GetX never disposes controllers by
/// itself: without this they outlive logout and the next account sees the
/// previous user's profile, polls (isMyPoll / isVoted) and chats.
///
/// Called by SecureStorageService whenever tokens are saved or cleared, so no
/// login or logout path can skip it.
///
/// Any new controller or service that keeps per-user data must be added here.
class SessionManager {
  SessionManager._();

  static void reset() {
    _ifCreated<NotificationWebSocketService>((s) => s.disconnect());
    _ifCreated<ChatWebSocketService>((s) => s.resetSession());
    _ifCreated<MessageRequestWebSocketService>((s) => s.resetSession());

    _delete<MessageController>();
    _delete<NotificationsController>();
    _delete<NotificationNavigationController>();
    _delete<ProfileController>();
    _delete<HomeController>();
    _delete<FollowersController>();
    _delete<FollowingController>();
    _delete<RecentActivityController>();
    _delete<MyPollsController>();
    _delete<SavedPollsController>();
    _delete<AllDraftPollsController>();
    _delete<CreatePollController>();
    _delete<CreatePollFlowController>();
    _delete<SharedPollController>();
    _delete<OnboardingController>();
    _delete<AccountPrivacyController>();
    _delete<BottomNavController>();

    // Cached feed cards. Screens look it up without registering it, so put a
    // fresh one back straight away.
    _delete<PollSyncController>();
    Get.put(PollSyncController(), permanent: true);
  }

  static void _delete<T>() {
    if (Get.isRegistered<T>()) Get.delete<T>(force: true);
  }

  /// Runs [action] only if the service was actually instantiated.
  static void _ifCreated<T>(void Function(T) action) {
    if (Get.isRegistered<T>() && !Get.isPrepared<T>()) action(Get.find<T>());
  }
}
