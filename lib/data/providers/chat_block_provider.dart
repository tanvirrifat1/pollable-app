import 'package:get/get.dart';

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';

class ChatBlockProvider extends GetConnect {
  final SecureStorageService secureStorageService;

  ChatBlockProvider({
    required this.secureStorageService,
  });

  Future<Map<String, String>> _authHeaders() async {
    final token = await secureStorageService.getAccessToken();
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  Future<Response<dynamic>> blockUser(int userId) async {
    return post(
      '${ApiConstants.baseUrl}/chats/block/$userId/',
      {},
      headers: await _authHeaders(),
    );
  }

  Future<Response<dynamic>> unblockUser(int userId) async {
    return post(
      '${ApiConstants.baseUrl}/chats/unblock/$userId/',
      {},
      headers: await _authHeaders(),
    );
  }

  Future<Response<dynamic>> getBlockedUsers() async {
    return get(
      '${ApiConstants.baseUrl}/chats/block/list/',
      headers: await _authHeaders(),
    );
  }
}