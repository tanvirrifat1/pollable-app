import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';

class PollProvider {
  final SecureStorageService secureStorageService;

  PollProvider({
    required this.secureStorageService,
  });

  WebSocket? _socket;
  StreamSubscription? _subscription;

  Future<void> connect({
    required void Function(Map<String, dynamic> data) onData,
    required void Function(dynamic error) onError,
    required void Function() onDone,
  }) async {
    final token = await secureStorageService.getAccessToken();

    if (token == null || token.isEmpty) {
      throw 'Access token not found';
    }

    final uri = Uri.parse('${ApiConstants.pollsWs}?token=$token');

    _socket = await WebSocket.connect(uri.toString());

    _subscription = _socket!.listen(
          (event) {
        try {
          final decoded = jsonDecode(event.toString());
          if (decoded is Map<String, dynamic>) {
            onData(decoded);
          }
        } catch (e) {
          onError(e);
        }
      },
      onError: onError,
      onDone: onDone,
      cancelOnError: false,
    );
  }

  void getFeed({
    required int limit,
    required int offset,
  }) {
    final payload = {
      'action': 'get_feed',
      'limit': limit,
      'offset': offset,
    };

    _socket?.add(jsonEncode(payload));
  }

  Future<void> disconnect() async {
    await _subscription?.cancel();
    await _socket?.close();
    _subscription = null;
    _socket = null;
  }
}