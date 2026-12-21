import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../presentation/common_widgets/bottom_nav_controller.dart';
import '../presentation/home/binding/shared_poll_binding.dart';
import '../presentation/profile_section/controller/profile_controller.dart';
import '../presentation/home/shared_poll_screen.dart';

class DeepLinkService {
  DeepLinkService._();

  static final navigatorKey = GlobalKey<NavigatorState>();
  static StreamSubscription<Uri>? _subscription;

  static Future<void> init() async {
    final appLinks = AppLinks();

    final initialLink = await appLinks.getInitialLink();

    if (initialLink != null) {
      _handleUri(initialLink);
    }

    _subscription?.cancel();
    _subscription = appLinks.uriLinkStream.listen((uri) {
      _handleUri(uri);
    });
  }

  static void dispose() {
    _subscription?.cancel();
  }

  static void _handleUri(Uri uri) {
    if (uri.scheme == 'davebarzz' && uri.host == 'home') {
      _goHome(showPremiumWelcome: uri.queryParameters['premium'] == '1');
      return;
    }

    int? pollId;

    if ((uri.host == 'pollableapp.com' || uri.host == 'www.pollableapp.com') &&
        uri.pathSegments.length >= 2 &&
        uri.pathSegments[0] == 'poll') {
      pollId = int.tryParse(uri.pathSegments[1]);
    }

    if (uri.scheme == 'davebarzz' && uri.host == 'poll') {
      if (uri.pathSegments.isNotEmpty) {
        pollId = int.tryParse(uri.pathSegments.first);
      }
    }

    if (pollId == null) return;

    final context = navigatorKey.currentContext;
    if (context == null) return;

    Get.to(
          () => SharedPollScreen(pollId: pollId!),
      binding: SharedPollBinding(),
    );
  }

  /// Opened by the "Back to Home" button on the Stripe return page.
  static void _goHome({required bool showPremiumWelcome}) {
    final navigator = navigatorKey.currentState;
    if (navigator == null) return;

    navigator.popUntil((route) => route.isFirst);

    if (Get.isRegistered<BottomNavController>()) {
      Get.find<BottomNavController>().changeIndex(0);
    }

    if (!showPremiumWelcome) return;

    if (Get.isRegistered<ProfileController>()) {
      Get.find<ProfileController>().fetchProfile();
    }

    final context = navigatorKey.currentContext;
    if (context != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Welcome to Premium!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}