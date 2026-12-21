import '../../domain/repositories/device_token_repository.dart';
import '../providers/device_token_provider.dart';

class DeviceTokenRepositoryImpl implements DeviceTokenRepository {
  final DeviceTokenProvider provider;

  DeviceTokenRepositoryImpl({
    required this.provider,
  });

  @override
  Future<bool> registerDeviceToken({
    required String token,
    required String deviceType,
    required String deviceName,
  }) {
    return provider.registerDeviceToken(
      token: token,
      deviceType: deviceType,
      deviceName: deviceName,
    );
  }

  @override
  Future<bool> unregisterDeviceToken({
    required String token,
  }) {
    return provider.unregisterDeviceToken(token: token);
  }
}