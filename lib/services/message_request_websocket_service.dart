import 'package:davebarzz/config/api_constants.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../data/models/poll/message_request_model.dart';
import 'secure_storage_service.dart';

class MessageRequestWebSocketService {
  final SecureStorageService secureStorageService;

  MessageRequestWebSocketService({
    required this.secureStorageService,
  });

  WebSocketChannel? _channel;
  StreamSubscription? _subscription;

  final StreamController<List<MessageRequestModel>> _requestsController =
  StreamController<List<MessageRequestModel>>.broadcast();

  Stream<List<MessageRequestModel>> get requestsStream =>
      _requestsController.stream;

  final List<MessageRequestModel> _requests = [];

  bool _isConnected = false;
  bool _isConnecting = false;
  bool _manualDisconnect = false;

  Future<void> connect() async {
    if (_isConnected || _isConnecting) return;

    _isConnecting = true;
    _manualDisconnect = false;

    try {
      final token = await secureStorageService.getAccessToken();
      if (token == null || token.trim().isEmpty) {
        _isConnecting = false;
        return;
      }

      final uri = Uri.parse(
        '${ApiConstants.baseWsUrl}/ws/message-requests/?token=$token',
      );

      _channel = WebSocketChannel.connect(uri);
      await _channel!.ready;
      _isConnected = true;

      await _subscription?.cancel();

      _subscription = _channel!.stream.listen(
        _handleSocketEvent,
        onError: (error) {
          debugPrint('Message request WS error: $error');
          _isConnected = false;
          _isConnecting = false;
          _scheduleReconnect();
        },
        onDone: () {
          debugPrint('Message request WS closed');
          _isConnected = false;
          _isConnecting = false;
          _scheduleReconnect();
        },
        cancelOnError: true,
      );
    } catch (e) {
      debugPrint('Message request WS connect error: $e');
      _isConnected = false;
      _scheduleReconnect();
    } finally {
      _isConnecting = false;
    }
  }

  void _handleSocketEvent(dynamic event) {
    try {
      final decoded = event is String ? jsonDecode(event) : event;

      if (decoded is! Map<String, dynamic>) return;

      final type = decoded['type']?.toString();

      debugPrint('Message request WS type: $type');
      debugPrint('Message request WS payload: $decoded');

      if (type == 'message_requests') {
        final data = decoded['data'];

        if (data is List) {
          final parsed = data
              .whereType<Map<String, dynamic>>()
              .map(MessageRequestModel.fromJson)
              .where((e) => e.status.toLowerCase() == 'pending')
              .toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

          _requests
            ..clear()
            ..addAll(parsed);

          _emitRequests();
        }

        return;
      }

      if (type == 'message_request_created' ||
          type == 'message_request' ||
          type == 'new_message_request' ||
          type == 'new_request') {
        final data = decoded['data'];

        if (data is Map<String, dynamic>) {
          final request = MessageRequestModel.fromJson(data);

          if (request.status.toLowerCase() == 'pending') {
            _upsertRequest(request);
          }
        } else {
          // Backend's new_message_request event carries flat fields only,
          // so fetch the full, serialized pending list.
          refreshRequests();
        }

        return;
      }

      if (type == 'request_accepted' || type == 'request_rejected') {
        final requestId = int.tryParse('${decoded['request_id'] ?? ''}');
        if (requestId != null) {
          _requests.removeWhere((e) => e.id == requestId);
          _emitRequests();
        }
        return;
      }

      if (type == 'message_request_update') {
        final requestId = decoded['message_request_id'] ??
            decoded['request_id'] ??
            decoded['id'] ??
            0;

        final status = (decoded['status'] ?? '').toString().toLowerCase();

        if (requestId is! int || requestId == 0) return;

        if (status == 'accepted' ||
            status == 'rejected' ||
            status == 'deleted') {
          _requests.removeWhere((e) => e.id == requestId);
          _emitRequests();
          return;
        }

        final data = decoded['data'];
        if (data is Map<String, dynamic>) {
          final request = MessageRequestModel.fromJson(data);

          if (request.status.toLowerCase() == 'pending') {
            _upsertRequest(request);
          } else {
            _requests.removeWhere((e) => e.id == request.id);
            _emitRequests();
          }
        } else {
          refreshRequests();
        }

        return;
      }

      if (type == 'message_request_accepted' ||
          type == 'message_request_rejected' ||
          type == 'message_request_deleted') {
        final requestId = decoded['message_request_id'] ??
            decoded['request_id'] ??
            decoded['id'] ??
            0;

        if (requestId is int && requestId != 0) {
          _requests.removeWhere((e) => e.id == requestId);
          _emitRequests();
        }

        return;
      }
    } catch (e) {
      debugPrint('Message request WS parse error: $e');
      debugPrint('Raw message request WS event: $event');
    }
  }

  /// Asks the server to resend the pending requests list.
  void refreshRequests() {
    if (!_isConnected || _channel == null) return;
    try {
      _channel!.sink.add(jsonEncode({'action': 'get_pending_requests'}));
    } catch (e) {
      debugPrint('Message request WS refresh error: $e');
    }
  }

  void _upsertRequest(MessageRequestModel request) {
    final index = _requests.indexWhere((e) => e.id == request.id);

    if (index == -1) {
      _requests.insert(0, request);
    } else {
      _requests[index] = request;
    }

    _requests.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _emitRequests();
  }

  void _emitRequests() {
    if (!_requestsController.isClosed) {
      _requestsController.add(List<MessageRequestModel>.from(_requests));
    }
  }

  void _scheduleReconnect() {
    if (_manualDisconnect) return;

    Future.delayed(const Duration(seconds: 2), () {
      if (!_isConnected && !_manualDisconnect) {
        connect();
      }
    });
  }

  Future<void> disconnect() async {
    _manualDisconnect = true;
    _isConnected = false;
    _isConnecting = false;

    await _subscription?.cancel();
    _subscription = null;

    await _channel?.sink.close();
    _channel = null;
  }

  /// Closes the socket and forgets the signed-in user's requests.
  void resetSession() {
    disconnect();
    _requests.clear();
  }

  void dispose() {
    disconnect();
    _requestsController.close();
  }
}