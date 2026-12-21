import 'package:get_storage/get_storage.dart';

class StorageService {
  final GetStorage _box = GetStorage();

  static const String accessTokenKey = 'access_token';
  static const String refreshTokenKey = 'refresh_token';

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _box.write(accessTokenKey, accessToken);
    await _box.write(refreshTokenKey, refreshToken);
  }

  String? getAccessToken() {
    final value = _box.read(accessTokenKey);
    return value?.toString();
  }

  String? getRefreshToken() {
    final value = _box.read(refreshTokenKey);
    return value?.toString();
  }

  Future<void> clearTokens() async {
    await _box.remove(accessTokenKey);
    await _box.remove(refreshTokenKey);
  }
}