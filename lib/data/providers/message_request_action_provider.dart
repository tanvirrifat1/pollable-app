import 'package:get/get.dart';

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';

class MessageRequestActionProvider extends GetConnect {
  final SecureStorageService secureStorageService;

  MessageRequestActionProvider({
    required this.secureStorageService,
  });

  Future<Map<String, String>> _authHeaders() async {
    final token = await secureStorageService.getAccessToken();
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  Future<Response<dynamic>> rejectMessageRequest(int requestId) async {
    return post(
      '${ApiConstants.baseUrl}/chats/requests/$requestId/reject/',
      {},
      headers: await _authHeaders(),
    );
  }

  Future<Response<dynamic>> deleteMessageRequest(int requestId) async {
    return delete(
      '${ApiConstants.baseUrl}/chats/requests/$requestId/delete/',
      headers: await _authHeaders(),
    );
  }
}