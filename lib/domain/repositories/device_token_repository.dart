abstract class DeviceTokenRepository {
  Future<bool> registerDeviceToken({
    required String token,
    required String deviceType,
    required String deviceName,
  });

  Future<bool> unregisterDeviceToken({
    required String token,
  });
}