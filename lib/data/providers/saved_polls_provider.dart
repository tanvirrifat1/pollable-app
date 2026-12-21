import 'dart:convert';
import 'dart:io';

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';

class SavedPollsProvider {
  final SecureStorageService secureStorageService;

  SavedPollsProvider({required this.secureStorageService});

  Future<List<dynamic>> getSavedPolls() async {
    final token = await secureStorageService.getAccessToken();

    final uri = Uri.parse("${ApiConstants.baseUrl}/polls/?action=bookmark_polls");

    final client = HttpClient();

    try {
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.authorizationHeader, "Bearer $token");
      request.headers.set(HttpHeaders.acceptHeader, "application/json");

      final response = await request.close();
      final body = await response.transform(utf8.decoder).join();

      final decoded = jsonDecode(body);

      if (decoded is Map && decoded["success"] == true) {
        final data = decoded["data"];
        // Older backends send `{}` instead of `[]` for an empty list.
        return data is List ? data : [];
      }

      return [];
    } finally {
      client.close();
    }
  }
}