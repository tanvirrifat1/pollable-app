import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../config/api_constants.dart';
import 'secure_storage_service.dart';

class NotificationWebSocketService {
  final SecureStorageService secureStorageService;

  NotificationWebSocketService({
    required this.secureStorageService,
  });

  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  final StreamController<Map<String, dynamic>> _streamController =
  StreamController<Map<String, dynamic>>.broadcast();

  Stream<Map<String, dynamic>> get stream => _streamController.stream;

  bool get isConnected => _channel != null;

  Future<void> connect() async {
    if (_channel != null) return;

    final token = await secureStorageService.getAccessToken();
    if (token == null || token.isEmpty) {
      throw Exception('Access token not found');
    }

    final wsUrl =
        '${ApiConstants.baseWsUrl}/ws/notifications/?token=$token';

    _channel = WebSocketChannel.connect(Uri.parse(wsUrl));
    _channel!.ready.catchError((e) {
      debugPrint('Notification WS connect error: $e');
    });

    _subscription = _channel!.stream.listen(
          (event) {
        try {
          final decoded = jsonDecode(event);
          if (decoded is Map<String, dynamic>) {
            _streamController.add(decoded);
          }
        } catch (_) {}
      },
      onError: (error) {
        _streamController.addError(error);
      },
      onDone: () {
        disconnect();
      },
      cancelOnError: false,
    );
  }

  void send(Map<String, dynamic> message) {
    if (_channel == null) {
      throw Exception('Notification socket is not connected');
    }
    _channel!.sink.add(jsonEncode(message));
  }

  void disconnect() {
    _subscription?.cancel();
    _subscription = null;
    _channel?.sink.close();
    _channel = null;
  }

  void dispose() {
    disconnect();
    _streamController.close();
  }
}