import 'package:davebarzz/services/app_snackbar.dart';
import 'package:davebarzz/presentation/common_widgets/bottom_nav_shell.dart';
import 'package:davebarzz/presentation/common_widgets/poll_sync_controller.dart';
import 'package:davebarzz/presentation/home/home.dart';
import 'package:davebarzz/presentation/sign_in/sign_in.dart';
import 'package:davebarzz/services/deep_link_service.dart';
import 'package:davebarzz/services/push_notification_service.dart';
import 'package:davebarzz/services/secure_storage_service.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:davebarzz/config/theme.dart';
import 'package:davebarzz/config/theme_manager.dart';
import 'package:davebarzz/data/providers/ads_provider.dart';
import 'package:davebarzz/data/repositories/ads_repository_impl.dart';
import 'package:davebarzz/domain/repositories/ads_repository.dart';
import 'package:davebarzz/domain/usecases/get_ads_usecase.dart';
import 'package:davebarzz/domain/usecases/record_ad_response_usecase.dart';
import 'package:davebarzz/firebase_options.dart';

final PushNotificationService pushNotificationService = PushNotificationService();

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = true;

  // Firebase (push notifications) is only configured for Android/iOS;
  // DefaultFirebaseOptions throws on web, so the web build skips it.
  if (!kIsWeb) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );

    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    await pushNotificationService.initialize();
  }

  await DeepLinkService.init();
  Get.put(SecureStorageService(), permanent: true);

  if (!Get.isRegistered<PollSyncController>()) {
    Get.put(PollSyncController(), permanent: true);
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

  // Show the theme picked last time on this device from the first frame.
  await ThemeManager.getInstance().loadLocal();

  runApp(const MyApp());
}

final ThemeManager themeManager = ThemeManager.getInstance();

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      builder: (ctx, _) => const MyMaterialApp(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  Future<bool> _isLoggedIn() async {
    final secureStorage = Get.find<SecureStorageService>();
    final token = await secureStorage.getAccessToken();

    return token != null && token.trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _isLoggedIn(),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final isLoggedIn = snapshot.data == true;

        if (isLoggedIn) {
          return const BottomNavShell();
        }

        return const HomeScreen();
      },
    );
  }
}

class MyMaterialApp extends StatefulWidget {
  const MyMaterialApp({super.key});

  @override
  State<MyMaterialApp> createState() => _MyMaterialAppState();
}

class _MyMaterialAppState extends State<MyMaterialApp> {
  void _toggleTheme() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void initState() {
    super.initState();
    themeManager.addListener(_toggleTheme);
  }

  @override
  void dispose() {
    themeManager.removeListener(_toggleTheme);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: DeepLinkService.navigatorKey,
      scaffoldMessengerKey: AppSnackbar.messengerKey,
      debugShowCheckedModeBanner: false,
      title: 'Poll Swipe',
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: themeManager.themeMode,
      home: const AuthGate(),
    );
  }
}