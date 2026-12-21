import 'dart:convert';
import 'dart:io';

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';

class FollowerProvider {
  final SecureStorageService secureStorageService;

  FollowerProvider({
    required this.secureStorageService,
  });

  Future<Map<String, dynamic>> getFollowers({
    int page = 1,
    int? userId,
  }) async {
    final accessToken = await secureStorageService.getAccessToken();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Access token not found');
    }

    final query = <String, String>{
      'page': '$page',
      if (userId != null) 'user_id': '$userId',
    };

    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/social/followers/',
    ).replace(queryParameters: query);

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

      throw Exception('Failed to fetch followers');
    } finally {
      client.close(force: true);
    }
  }
}