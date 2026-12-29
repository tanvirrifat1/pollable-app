import 'package:davebarzz/config/api_constants.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:davebarzz/services/secure_storage_service.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../data/models/poll/chat_message_model.dart';
import '../data/models/poll/chat_room_model.dart';
import '../data/models/poll/chat_user_model.dart';
import '../domain/entities/chat_message_entity.dart';

class ChatWebSocketService {
  final SecureStorageService secureStorageService;

  ChatWebSocketService({
    required this.secureStorageService,
  });

  WebSocketChannel? _chatListChannel;
  final Map<String, WebSocketChannel> _roomChannels = {};

  final StreamController<List<ChatRoomModel>> _chatListController =
  StreamController.broadcast();

  final Map<String, StreamController<List<ChatMessageModel>>>
  _messagesControllers = {};

  final Map<String, StreamController<Map<String, dynamic>>> _metaControllers =
  {};

  List<ChatRoomModel> _rooms = [];
  final Map<String, List<ChatMessageModel>> _messages = {};

  int _currentUserId = 0;

  Stream<List<ChatRoomModel>> get chatListStream => _chatListController.stream;

  Stream<List<ChatMessageModel>> messagesStream(String roomUuid) {
    return _messagesControllers
        .putIfAbsent(roomUuid, () => StreamController.broadcast())
        .stream;
  }

  Stream<Map<String, dynamic>> roomMetaStream(String roomUuid) {
    return _metaControllers
        .putIfAbsent(roomUuid, () => StreamController.broadcast())
        .stream;
  }

  Future<String?> _getToken() async {
    return await secureStorageService.getAccessToken();
  }

  void setCurrentUserId(int userId) {
    _currentUserId = userId;
  }

  Future<void> connectChatList() async {
    final token = await _getToken();
    if (token == null || token.isEmpty) return;

    await disconnectChatList();

    final url = Uri.parse('${ApiConstants.baseWsUrl}/ws/chats/?token=$token');
    _chatListChannel = WebSocketChannel.connect(url);
    _chatListChannel!.ready.catchError((e) {
      debugPrint('Chat list WS connect error: $e');
    });

    _chatListChannel!.stream
        .handleError((e) => debugPrint('Chat list WS error: $e'))
        .listen((event) {
      final decoded = jsonDecode(event);

      if (decoded['type'] == 'chat_list') {
        _rooms = (decoded['data'] as List<dynamic>? ?? [])
            .map((e) => ChatRoomModel.fromJson(e))
            .toList();

        _sortRooms();
        _chatListController.add(List.from(_rooms));
      } else if (decoded['type'] == 'new_message') {
        _patchRoomWithNewMessage(
          ChatMessageModel.fromJson(decoded['data']),
          readCount: decoded['read_count'],
        );
      } else if (decoded['type'] == 'user_status_changed') {
        _patchUserPresence(decoded);
      }
    });
  }

  Future<void> disconnectChatList() async {
    await _chatListChannel?.sink.close();
    _chatListChannel = null;
  }

  Future<void> connectRoom(String roomUuid) async {
    final token = await _getToken();
    if (token == null || token.isEmpty) return;

    await disconnectRoom(roomUuid);

    final url =
    Uri.parse('${ApiConstants.baseWsUrl}/ws/chats/$roomUuid/?token=$token');

    final channel = WebSocketChannel.connect(url);
    channel.ready.catchError((e) {
      debugPrint('Chat room WS connect error: $e');
    });
    _roomChannels[roomUuid] = channel;

    channel.stream
        .handleError((e) => debugPrint('Chat room WS error: $e'))
        .listen((event) {
      final decoded = jsonDecode(event);
      final type = decoded['type'];

      if (type == 'message_list') {
        final list = (decoded['data'] as List<dynamic>? ?? [])
            .map((e) => ChatMessageModel.fromJson(e))
            .toList()
          ..sort((a, b) => a.createdAt.compareTo(b.createdAt));

        _messages[roomUuid] = list;

        _messagesControllers
            .putIfAbsent(roomUuid, () => StreamController.broadcast())
            .add(List.from(list));

        _metaControllers
            .putIfAbsent(roomUuid, () => StreamController.broadcast())
            .add({'type': 'message_list_loaded'});

        return;
      }

      if (type == 'new_message') {
        final message = ChatMessageModel.fromJson(decoded['data']);

        final current = List<ChatMessageModel>.from(
          _messages[roomUuid] ?? [],
        );

        current.add(message);
        current.sort((a, b) => a.createdAt.compareTo(b.createdAt));

        _messages[roomUuid] = current;

        _messagesControllers
            .putIfAbsent(roomUuid, () => StreamController.broadcast())
            .add(List.from(current));

        _patchRoomWithNewMessage(
          message,
          readCount: decoded['read_count'],
        );

        return;
      }

      if (type == 'message_deleted') {
        final messageId = _toInt(decoded['message_id']);

        final current = List<ChatMessageModel>.from(
          _messages[roomUuid] ?? [],
        );

        current.removeWhere((e) => e.id == messageId);
        current.sort((a, b) => a.createdAt.compareTo(b.createdAt));

        _messages[roomUuid] = current;

        _messagesControllers
            .putIfAbsent(roomUuid, () => StreamController.broadcast())
            .add(List.from(current));

        _patchRoomAfterMessageDelete(
          roomUuid: roomUuid,
          deletedMessageId: messageId,
          readCount: decoded['read_count'],
        );

        _metaControllers
            .putIfAbsent(roomUuid, () => StreamController.broadcast())
            .add(decoded);

        return;
      }

      if (type == 'user_status_changed') {
        _metaControllers
            .putIfAbsent(roomUuid, () => StreamController.broadcast())
            .add(decoded);

        _patchUserPresence(decoded);

        final roomIndex = _rooms.indexWhere((e) => e.roomUuid == roomUuid);
        if (roomIndex == -1) return;

        final room = _rooms[roomIndex];

        final unreadCount =
            _extractUnreadCount(decoded['read_count']) ??
                room.readInfo.unreadCount;

        final status = _extractStatusForMessage(
          message: room.lastMessage,
          readCount: decoded['read_count'],
        ) ??
            room.readInfo.status;

        _rooms[roomIndex] = ChatRoomModel(
          id: room.id,
          roomUuid: room.roomUuid,
          createdBy: room.createdBy,
          creatorUsername: room.creatorUsername,
          creatorName: room.creatorName,
          isGroup: room.isGroup,
          image: room.image,
          fullImage: room.fullImage,
          createdAt: room.createdAt,
          members: room.members,
          lastMessage: room.lastMessage,
          readInfo: ChatReadInfoModel(
            unreadCount: unreadCount,
            status: status,
          ),
        );

        _sortRooms();
        _chatListController.add(List.from(_rooms));
      }
    });
  }

  Future<void> sendMessage({
    required String roomUuid,
    required String content,
    required String messageType,
    String? image,
    int? replyTo,
  }) async {
    final channel = _roomChannels[roomUuid];
    if (channel == null) return;

    channel.sink.add(
      jsonEncode({
        'type': 'chat_message',
        'content': content,
        'message_type': messageType,
        'image': image,
        'reply_to': replyTo,
      }),
    );
  }

  Future<void> deleteMessage({
    required String roomUuid,
    required int messageId,
  }) async {
    final channel = _roomChannels[roomUuid];
    if (channel == null) return;

    channel.sink.add(
      jsonEncode({
        'type': 'message_deleted',
        'message_id': messageId,
      }),
    );
  }

  Future<void> disconnectRoom(String roomUuid) async {
    await _roomChannels[roomUuid]?.sink.close();
    _roomChannels.remove(roomUuid);
  }

  void _patchRoomWithNewMessage(
      ChatMessageModel message, {
        Map<String, dynamic>? readCount,
      }) {
    final roomIndex = _rooms.indexWhere(
          (e) => e.roomUuid == message.chatRoomUuid,
    );

    if (roomIndex == -1) return;

    final room = _rooms[roomIndex];

    final unreadCount =
        _extractUnreadCount(readCount) ?? room.readInfo.unreadCount;

    final status = _extractStatusForMessage(
      message: message,
      readCount: readCount,
    ) ??
        room.readInfo.status;

    _rooms[roomIndex] = ChatRoomModel(
      id: room.id,
      roomUuid: room.roomUuid,
      createdBy: room.createdBy,
      creatorUsername: room.creatorUsername,
      creatorName: room.creatorName,
      isGroup: room.isGroup,
      image: room.image,
      fullImage: room.fullImage,
      createdAt: room.createdAt,
      members: room.members,
      lastMessage: message,
      readInfo: ChatReadInfoModel(
        unreadCount: unreadCount,
        status: status,
      ),
    );

    _sortRooms();
    _chatListController.add(List.from(_rooms));
  }

  void _patchRoomAfterMessageDelete({
    required String roomUuid,
    required int deletedMessageId,
    Map<String, dynamic>? readCount,
  }) {
    final roomIndex = _rooms.indexWhere((e) => e.roomUuid == roomUuid);
    if (roomIndex == -1) return;

    final room = _rooms[roomIndex];

    final currentMessages = List<ChatMessageModel>.from(
      _messages[roomUuid] ?? [],
    );

    ChatMessageModel? lastMessage;

    if (currentMessages.isNotEmpty) {
      currentMessages.sort((a, b) => a.createdAt.compareTo(b.createdAt));
      lastMessage = currentMessages.last;
    }

    final unreadCount =
        _extractUnreadCount(readCount) ?? room.readInfo.unreadCount;

    final status = _extractStatusForMessage(
      message: lastMessage,
      readCount: readCount,
    ) ??
        room.readInfo.status;

    _rooms[roomIndex] = ChatRoomModel(
      id: room.id,
      roomUuid: room.roomUuid,
      createdBy: room.createdBy,
      creatorUsername: room.creatorUsername,
      creatorName: room.creatorName,
      isGroup: room.isGroup,
      image: room.image,
      fullImage: room.fullImage,
      createdAt: room.createdAt,
      members: room.members,
      lastMessage: lastMessage,
      readInfo: ChatReadInfoModel(
        unreadCount: unreadCount,
        status: status,
      ),
    );

    _sortRooms();
    _chatListController.add(List.from(_rooms));
  }

  void _patchUserPresence(Map<String, dynamic> event) {
    final userId = _toInt(event['user_id']);
    if (userId == 0) return;

    final isActive = event['is_active'] == true;

    _rooms = _rooms.map((room) {
      final patchedMembers = room.members.map((member) {
        if (member.user == userId) {
          return ChatMemberModel(
            id: member.id,
            user: member.user,
            userData: ChatUserModel(
              id: member.userData.id,
              username: member.userData.username,
              name: member.userData.name,
              image: member.userData.image,
              fullImage: member.userData.fullImage,
              phone: member.userData.phone,
              isActive: isActive,
              lastSeen: DateTime.now(),
            ),
            isAdmin: member.isAdmin,
            isActive: isActive,
            joinedAt: member.joinedAt,
            lastSeen: DateTime.now(),
          );
        }

        return member as ChatMemberModel;
      }).toList();

      return ChatRoomModel(
        id: room.id,
        roomUuid: room.roomUuid,
        createdBy: room.createdBy,
        creatorUsername: room.creatorUsername,
        creatorName: room.creatorName,
        isGroup: room.isGroup,
        image: room.image,
        fullImage: room.fullImage,
        createdAt: room.createdAt,
        members: patchedMembers,
        lastMessage: room.lastMessage,
        readInfo: room.readInfo,
      );
    }).toList();

    _chatListController.add(List.from(_rooms));
  }

  int? _extractUnreadCount(Map<String, dynamic>? readCount) {
    if (readCount == null) return null;

    final statuses = readCount['read_status'] as List<dynamic>? ?? [];
    if (statuses.isEmpty) return null;

    final mine = statuses.firstWhere(
          (e) => e is Map<String, dynamic> && _toInt(e['user_id']) == _currentUserId,
      orElse: () => null,
    );

    if (mine == null || mine is! Map<String, dynamic>) return 0;

    return _toInt(mine['unread_count']);
  }

  String? _extractStatusForMessage({
    required ChatMessageEntity? message,
    required Map<String, dynamic>? readCount,
  }) {
    if (message == null || readCount == null) return null;

    final statuses = readCount['read_status'] as List<dynamic>? ?? [];
    if (statuses.isEmpty) return null;

    // My outgoing message er Seen/Sent receiver er unread_count er upor depend korbe.
    if (message.sender == _currentUserId) {
      final other = statuses.firstWhere(
            (e) =>
        e is Map<String, dynamic> &&
            _toInt(e['user_id']) != _currentUserId,
        orElse: () => null,
      );

      if (other == null || other is! Map<String, dynamic>) return null;

      final otherUnreadCount = _toInt(other['unread_count']);

      return otherUnreadCount == 0 ? 'read' : 'sent';
    }

    final mine = statuses.firstWhere(
          (e) =>
      e is Map<String, dynamic> &&
          _toInt(e['user_id']) == _currentUserId,
      orElse: () => null,
    );

    if (mine == null || mine is! Map<String, dynamic>) return null;

    final myUnreadCount = _toInt(mine['unread_count']);
    return myUnreadCount == 0 ? 'read' : 'sent';
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  void _sortRooms() {
    _rooms.sort((a, b) {
      final aDate = a.lastMessage?.createdAt ?? a.createdAt;
      final bDate = b.lastMessage?.createdAt ?? b.createdAt;
      return bDate.compareTo(aDate);
    });
  }

  /// Closes the sockets and forgets the signed-in user's rooms and messages.
  void resetSession() {
    disconnectChatList();

    for (final roomId in _roomChannels.keys.toList()) {
      disconnectRoom(roomId);
    }

    _rooms = [];
    _messages.clear();
    _currentUserId = 0;
  }

  void dispose() {
    disconnectChatList();

    for (final roomId in _roomChannels.keys.toList()) {
      disconnectRoom(roomId);
    }

    _chatListController.close();

    for (final controller in _messagesControllers.values) {
      controller.close();
    }

    for (final controller in _metaControllers.values) {
      controller.close();
    }
  }
}