import 'dart:convert';
import 'dart:io';

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';

class OtherProfileProvider {
  final SecureStorageService secureStorageService;

  OtherProfileProvider({required this.secureStorageService});

  Future<String?> _getToken() async {
    final dynamic token = await secureStorageService.getAccessToken();
    if (token is String && token.isNotEmpty) {
      return token;
    }
    return null;
  }

  Future<Map<String, dynamic>> getOtherUserProfile({required int userId}) async {
    final token = await _getToken();
    if (token == null) {
      throw Exception('Token not found');
    }

    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/accounts/profile/?user_id=$userId',
    );

    final client = HttpClient();

    try {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Failed to fetch profile');
      }

      return jsonDecode(body) as Map<String, dynamic>;
    } finally {
      client.close(force: true);
    }
  }

  Future<Map<String, dynamic>> getOtherUserPolls({required int userId}) async {
    final token = await _getToken();
    if (token == null) {
      throw Exception('Token not found');
    }

    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/polls/?action=user_polls&user_id=$userId',
    );

    final client = HttpClient();

    try {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');

      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Failed to fetch polls');
      }

      return jsonDecode(body) as Map<String, dynamic>;
    } finally {
      client.close(force: true);
    }
  }
}