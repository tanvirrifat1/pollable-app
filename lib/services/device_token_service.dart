import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';

class DeviceTokenService {
  Future<String?> getDeviceToken() async {
    // TODO: Replace with FirebaseMessaging.instance.getToken()
    return null;
  }

  Future<String> getDeviceType() async {
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    return 'unknown';
  }

  Future<String> getDeviceName() async {
    final deviceInfo = DeviceInfoPlugin();

    if (Platform.isAndroid) {
      final info = await deviceInfo.androidInfo;
      return '${info.manufacturer} ${info.model}'.trim();
    }

    if (Platform.isIOS) {
      final info = await deviceInfo.iosInfo;
      return info.utsname.machine;
    }

    return 'Unknown Device';
  }
}