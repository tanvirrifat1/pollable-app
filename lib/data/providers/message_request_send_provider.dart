import 'package:get/get.dart';

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';

class MessageRequestSendProvider extends GetConnect {
  final SecureStorageService secureStorageService;

  MessageRequestSendProvider({
    required this.secureStorageService,
  });

  Future<Map<String, String>> _authHeaders() async {
    final token = await secureStorageService.getAccessToken();
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  Future<Response<dynamic>> sendMessageRequest({
    required int receiverId,
    required String message,
  }) async {
    return post(
      '${ApiConstants.baseUrl}/chats/requests/',
      {
        'receiver_id': receiverId,
        'message_requests': message,
      },
      headers: await _authHeaders(),
    );
  }
}