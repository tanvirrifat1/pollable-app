import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';

class AccountPrivacyProvider {
  final SecureStorageService secureStorageService;

  AccountPrivacyProvider({
    required this.secureStorageService,
  });

  Future<Map<String, dynamic>> updateAccountPrivacy({
    required bool isPrivate,
  }) async {
    final token = await secureStorageService.getAccessToken();

    if (token == null || token.isEmpty) {
      throw Exception('Unauthorized user');
    }

    final uri = Uri.parse(
      '${ApiConstants.baseUrl}/accounts/profile/update-privacy/',
    );

    final request = http.MultipartRequest('PUT', uri)
      ..headers.addAll({
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      })
      ..fields['private_mode'] = isPrivate ? 'private' : 'public';

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    final Map<String, dynamic> jsonMap = jsonDecode(response.body);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonMap;
    }

    throw Exception(
      jsonMap['message']?.toString() ?? 'Failed to update account privacy',
    );
  }
}