import 'dart:convert';
import 'dart:io';

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';

class RecentActivityProvider {
  final SecureStorageService secureStorageService;

  RecentActivityProvider({
    required this.secureStorageService,
  });

  Future<Map<String, dynamic>> getRecentActivities({
    int page = 1,
  }) async {
    final accessToken = await secureStorageService.getAccessToken();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Access token not found');
    }

    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/social/activities/?page=$page',
    );

    final client = HttpClient();

    try {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');

      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();

      if (response.statusCode >= 200 && response.statusCode < 300) {
        if (body.isEmpty) {
          return <String, dynamic>{};
        }

        final decoded = jsonDecode(body);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      }

      throw Exception('Failed to fetch recent activities');
    } finally {
      client.close(force: true);
    }
  }

  Future<void> deleteRecentActivity({
    required int activityId,
  }) async {
    final accessToken = await secureStorageService.getAccessToken();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Access token not found');
    }

    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/social/activities/$activityId/delete/',
    );

    final client = HttpClient();

    try {
      final request = await client.deleteUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $accessToken');

      final response = await request.close();
      print(response.statusCode);

      if (response.statusCode != 204) {
        throw Exception('Failed to delete activity');
      }
    } finally {
      client.close(force: true);
    }
  }
}