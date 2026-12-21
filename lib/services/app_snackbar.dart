import 'package:flutter/material.dart';

/// App-wide snackbars.
///
/// The app root is a plain [MaterialApp] (not GetMaterialApp), so
/// `Get.snackbar` has no overlay to draw into and silently shows nothing.
/// This goes through a global [ScaffoldMessengerState] instead, so it works
/// from controllers without a BuildContext.
class AppSnackbar {
  AppSnackbar._();

  static final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  /// [snackPosition] is accepted (and ignored) so `Get.snackbar` call sites
  /// can switch over unchanged; Material snackbars always show at the bottom.
  static void show(
    String title,
    String message, {
    Object? snackPosition,
  }) {
    final messenger = messengerKey.currentState;
    if (messenger == null) return;

    final isError = title.toLowerCase() == 'error';
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError ? Colors.red.shade700 : null,
          content: Text(message),
        ),
      );
  }
}
