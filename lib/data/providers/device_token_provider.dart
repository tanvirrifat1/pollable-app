import 'package:davebarzz/services/http_json_body.dart';
import 'dart:convert';
import 'dart:io';

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';

class DeviceTokenProvider {
  final SecureStorageService secureStorageService;

  DeviceTokenProvider({
    required this.secureStorageService,
  });

  Future<bool> registerDeviceToken({
    required String token,
    required String deviceType,
    required String deviceName,
  }) async {
    final accessToken = await secureStorageService.getAccessToken();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Access token not found');
    }

    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/social/device-token/register/',
    );

    final client = HttpClient();

    try {
      final request = await client.postUrl(uri);

      final payload = jsonEncode({
        'token': token,
        'device_type': deviceType,
        'device_name': deviceName,
      });

      final bytes = utf8.encode(payload);

      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json; charset=utf-8',
      );
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');
      request.contentLength = bytes.length;

      print('URL: $uri');
      print('PAYLOAD: $payload');

      request.add(bytes);

      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();

      print('STATUS: ${response.statusCode}');
      print('BODY: $body');

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (body.isEmpty) return true;
        final decoded = jsonDecode(body);
        return decoded is Map<String, dynamic> && decoded['success'] == true;
      }

      return false;
    } finally {
      client.close(force: true);
    }
  }

  Future<bool> unregisterDeviceToken({
    required String token,
  }) async {
    final accessToken = await secureStorageService.getAccessToken();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Access token not found');
    }

    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/social/device-token/unregister/',
    );

    final client = HttpClient();

    try {
      final request = await client.postUrl(uri);
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');

      writeJsonBody(request, jsonEncode({
        'token': token,
      }));

      final response = await request.close();
      return response.statusCode == 204 ||
          (response.statusCode >= 200 && response.statusCode < 300);
    } finally {
      client.close(force: true);
    }
  }
}