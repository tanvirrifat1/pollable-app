import 'dart:convert';
import 'dart:io';

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';
import '../models/ads/ad_model.dart';

class AdsProvider {
  final SecureStorageService secureStorageService;

  AdsProvider({
    required this.secureStorageService,
  });

  Future<String?> _getToken() async {
    final token = await secureStorageService.getAccessToken();
    if (token is String && token.trim().isNotEmpty) {
      return token.trim();
    }
    return null;
  }

  Future<List<AdModel>> getAds() async {
    final token = await _getToken();

    final uri = Uri.parse(ApiConstants.ads);
    final client = HttpClient();

    try {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');

      if (token != null) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }

      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Failed to fetch ads');
      }

      final decoded = jsonDecode(body);

      if (decoded is! Map<String, dynamic>) {
        return [];
      }

      final data = decoded['data'];

      if (data is! List) {
        return [];
      }

      return data
          .whereType<Map<String, dynamic>>()
          .map(AdModel.fromJson)
          .where((ad) => ad.isActive)
          .toList();
    } finally {
      client.close(force: true);
    }
  }

  Future<void> recordAdResponse({
    required int adId,
  }) async {
    final token = await _getToken();

    final uri = Uri.parse(ApiConstants.adResponse(adId));
    final client = HttpClient();

    try {
      final request = await client.postUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');

      if (token != null) {
        request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      }

      final response = await request.close();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Failed to record ad response');
      }
    } finally {
      client.close(force: true);
    }
  }
}