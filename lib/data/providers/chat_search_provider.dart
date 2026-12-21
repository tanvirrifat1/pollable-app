import 'package:get/get.dart';

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';
import '../models/poll/chat_message_model.dart';

class ChatSearchProvider extends GetConnect {
  final SecureStorageService secureStorageService;

  ChatSearchProvider({
    required this.secureStorageService,
  });

  Future<Map<String, String>> _authHeaders() async {
    final token = await secureStorageService.getAccessToken();
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  Future<List<ChatMessageModel>> searchMessages(String query) async {
    final encodedQuery = Uri.encodeQueryComponent(query);

    final response = await get(
      '${ApiConstants.baseUrl}/chats/search/?q=$encodedQuery',
      headers: await _authHeaders(),
    );
    print(response.statusCode);

    if (response.statusCode != 200 || response.body == null) {
      return [];
    }

    final body = response.body;
    if (body is! Map<String, dynamic>) {
      return [];
    }

    final data = body['data'];
    if (data is! Map<String, dynamic>) {
      return [];
    }

    final messages = data['messages'];
    if (messages is! List) {
      return [];
    }

    return messages
        .map((e) => ChatMessageModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }
}