import 'dart:convert';
import 'dart:io';

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';

class NotificationProvider {
  final SecureStorageService secureStorageService;

  NotificationProvider({
    required this.secureStorageService,
  });

  Future<bool> deleteNotification(int notificationId) async {
    final accessToken = await secureStorageService.getAccessToken();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Access token not found');
    }

    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/social/notifications/$notificationId/delete/',
    );

    final client = HttpClient();

    try {
      final request = await client.deleteUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');

      final response = await request.close();
      return response.statusCode == 204;
    } finally {
      client.close(force: true);
    }
  }

  Future<int> getUnreadNotificationCount() async {
    final accessToken = await secureStorageService.getAccessToken();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Access token not found');
    }

    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/social/notifications/unread-count/',
    );

    final client = HttpClient();

    try {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');

      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (body.isEmpty) return 0;
        final decoded = jsonDecode(body) as Map<String, dynamic>;
        final data = decoded['data'] as Map<String, dynamic>? ?? {};
        return data['unread_count'] ?? 0;
      }

      return 0;
    } finally {
      client.close(force: true);
    }
  }
}