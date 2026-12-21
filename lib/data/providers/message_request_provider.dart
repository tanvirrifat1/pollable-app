import 'package:get/get.dart';

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';

class MessageRequestProvider extends GetConnect {
  final SecureStorageService secureStorageService;

  MessageRequestProvider({
    required this.secureStorageService,
  });

  Future<Map<String, String>> _authHeaders() async {
    final token = await secureStorageService.getAccessToken();
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  Future<Response<dynamic>> acceptMessageRequest(int requestId) async {
    return post(
      '${ApiConstants.baseUrl}/chats/requests/$requestId/accept/',
      {},
      headers: await _authHeaders(),
    );
  }
}