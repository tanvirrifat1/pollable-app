import 'package:get/get.dart';

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';

class ChatDeleteProvider extends GetConnect {
  final SecureStorageService secureStorageService;

  ChatDeleteProvider({
    required this.secureStorageService,
  });

  Future<Map<String, String>> _authHeaders() async {
    final token = await secureStorageService.getAccessToken();
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  Future<Response<dynamic>> deleteChat(int chatId) async {
    return delete(
      '${ApiConstants.baseUrl}/chats/$chatId/delete/',
      headers: await _authHeaders(),
    );
  }
}