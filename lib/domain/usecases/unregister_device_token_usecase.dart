import '../repositories/device_token_repository.dart';

class UnregisterDeviceTokenUseCase {
  final DeviceTokenRepository repository;

  UnregisterDeviceTokenUseCase({
    required this.repository,
  });

  Future<bool> call({
    required String token,
  }) {
    return repository.unregisterDeviceToken(token: token);
  }
}