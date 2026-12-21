import 'dart:convert';
import 'dart:io';

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';

class SocialFollowProvider {
  final SecureStorageService secureStorageService;

  SocialFollowProvider({
    required this.secureStorageService,
  });

  Future<void> followUser({
    required int userId,
  }) async {
    final accessToken = await secureStorageService.getAccessToken();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Access token not found');
    }

    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/social/follow/$userId/',
    );

    final client = HttpClient();

    try {
      final request = await client.postUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $accessToken',
      );

      final response = await request.close();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Failed to follow user');
      }
    } finally {
      client.close(force: true);
    }
  }

  Future<void> unfollowUser({
    required int userId,
  }) async {
    final accessToken = await secureStorageService.getAccessToken();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Access token not found');
    }

    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/social/unfollow/$userId/',
    );

    final client = HttpClient();

    try {
      final request = await client.postUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $accessToken',
      );

      final response = await request.close();

      if (response.statusCode != 204 &&
          (response.statusCode < 200 || response.statusCode >= 300)) {
        throw Exception('Failed to unfollow user');
      }
    } finally {
      client.close(force: true);
    }
  }

  Future<bool> acceptFollowRequest({
    required int relationshipId,
  }) async {
    final accessToken = await secureStorageService.getAccessToken();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Access token not found');
    }

    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/social/follow-request-accept/$relationshipId/',
    );

    final client = HttpClient();

    try {
      final request = await client.postUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $accessToken',
      );

      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();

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
}