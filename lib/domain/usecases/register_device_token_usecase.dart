import '../repositories/device_token_repository.dart';

class RegisterDeviceTokenUseCase {
  final DeviceTokenRepository repository;

  RegisterDeviceTokenUseCase({
    required this.repository,
  });

  Future<bool> call({
    required String token,
    required String deviceType,
    required String deviceName,
  }) {
    return repository.registerDeviceToken(
      token: token,
      deviceType: deviceType,
      deviceName: deviceName,
    );
  }
}