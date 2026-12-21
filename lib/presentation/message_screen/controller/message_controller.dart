import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../data/models/poll/chat_room_model.dart';
import '../../../data/models/poll/message_request_model.dart';
import '../../../data/providers/chat_block_provider.dart';
import '../../../data/providers/chat_delete_provider.dart';
import '../../../data/providers/message_request_action_provider.dart';
import '../../../data/providers/message_request_provider.dart';
import '../../../data/providers/message_request_send_provider.dart';
import '../../../data/providers/profile_provider.dart';
import '../../../domain/entities/chat_message_entity.dart';
import '../../../domain/entities/chat_room_entity.dart';
import '../../../domain/repositories/chat_repository.dart';
import '../../../domain/usecases/connect_chat_list_usecase.dart';
import '../../../domain/usecases/connect_chat_room_usecase.dart';
import '../../../domain/usecases/delete_chat_message_usecase.dart';
import '../../../domain/usecases/search_chat_messages_usecase.dart';
import '../../../domain/usecases/send_chat_message_usecase.dart';
import '../../../services/chat_websocket_service.dart';
import '../../../services/message_request_websocket_service.dart';

enum ProfileMessageOpenType {
  newDraft,
  messageRequest,
  chat,
}

class MessageController extends GetxController {
  final ConnectChatListUsecase connectChatListUsecase;
  final ConnectChatRoomUsecase connectChatRoomUsecase;
  final SendChatMessageUsecase sendChatMessageUsecase;
  final ChatRepository chatRepository;
  final ProfileProvider profileProvider;
  final MessageRequestWebSocketService messageRequestWebSocketService;
  final MessageRequestProvider messageRequestProvider;
  final ChatWebSocketService chatWebSocketService;
  final SearchChatMessagesUsecase searchChatMessagesUsecase;
  final ChatBlockProvider chatBlockProvider;
  final DeleteChatMessageUsecase deleteChatMessageUsecase;
  final ChatDeleteProvider chatDeleteProvider;
  final MessageRequestSendProvider messageRequestSendProvider;
  final MessageRequestActionProvider messageRequestActionProvider;

  MessageController({
    required this.connectChatListUsecase,
    required this.connectChatRoomUsecase,
    required this.sendChatMessageUsecase,
    required this.chatRepository,
    required this.profileProvider,
    required this.messageRequestWebSocketService,
    required this.messageRequestProvider,
    required this.chatWebSocketService,
    required this.searchChatMessagesUsecase,
    required this.chatBlockProvider,
    required this.deleteChatMessageUsecase,
    required this.chatDeleteProvider,
    required this.messageRequestSendProvider,
    required this.messageRequestActionProvider,
  });

  final RxList<ChatRoomEntity> chatRooms = <ChatRoomEntity>[].obs;
  final RxList<ChatMessageEntity> messages = <ChatMessageEntity>[].obs;
  final RxList<MessageRequestModel> messageRequests = <MessageRequestModel>[].obs;

  final RxBool isLoadingChats = false.obs;
  final RxBool isLoadingMessages = false.obs;
  final RxBool isAcceptingRequest = false.obs;

  final Rxn<ChatRoomEntity> selectedRoom = Rxn<ChatRoomEntity>();
  final Rxn<ChatMessageEntity> replyMessage = Rxn<ChatMessageEntity>();
  final Rxn<MessageRequestModel> selectedMessageRequest =
  Rxn<MessageRequestModel>();

  final RxInt unreadDividerMessageId = (-1).obs;
  final RxString otherUserStatus = ''.obs;
  final RxInt currentUserId = 0.obs;

  final RxList<AssetPathEntity> galleryAlbums = <AssetPathEntity>[].obs;
  final Rxn<AssetPathEntity> selectedAlbum = Rxn<AssetPathEntity>();
  final RxList<AssetEntity> galleryAssets = <AssetEntity>[].obs;
  final Rxn<AssetEntity> selectedGalleryAsset = Rxn<AssetEntity>();

  final Rxn<File> selectedImageFile = Rxn<File>();
  final RxnString selectedImageDataUrl = RxnString();

  final RxBool isLoadingGallery = false.obs;
  final RxBool isOpeningCamera = false.obs;

  final ImagePicker _imagePicker = ImagePicker();

  final RxBool isLoadingMoreGallery = false.obs;
  final RxBool hasMoreGalleryImages = true.obs;
  final RxInt galleryPage = 0.obs;
  static const int galleryPageSize = 60;

  final Map<String, List<AssetEntity>> _albumAssetsCache = {};
  final Map<String, int> _albumTotalCache = {};

  final TextEditingController messageTextController = TextEditingController();
  final ScrollController chatScrollController = ScrollController();

  final TextEditingController searchTextController = TextEditingController();
  final RxList<ChatMessageEntity> searchedMessages = <ChatMessageEntity>[].obs;
  final RxBool isSearchingMessages = false.obs;

  final RxInt pendingScrollMessageId = 0.obs;
  final RxInt highlightedMessageId = 0.obs;
  Timer? _searchDebounce;

  final RxBool isBlockingUser = false.obs;
  final RxInt blockedUserId = 0.obs;
  final RxBool isCurrentChatBlocked = false.obs;
  final RxSet<int> blockedUserIds = <int>{}.obs;

  final RxBool isDeletingMessage = false.obs;
  final RxBool isDeletingChat = false.obs;

  final RxnInt draftReceiverId = RxnInt();
  final RxString draftReceiverName = ''.obs;
  final RxString draftReceiverUsername = ''.obs;
  final RxString draftReceiverImage = ''.obs;
  final RxString draftRoomUuid = ''.obs;

  final RxBool isInitialMessageRequestMode = false.obs;
  final RxBool isSendingInitialMessageRequest = false.obs;

  final RxBool isDeletingRequest = false.obs;

  StreamSubscription? _chatListSub;
  StreamSubscription? _messagesSub;
  StreamSubscription? _metaSub;
  StreamSubscription? _requestsSub;

  @override
  void onInit() {
    super.onInit();
    _init();
  }

  Future<void> _init() async {
    await loadCurrentUser();
    await loadBlockedUsers();
    await loadChatList();
    await loadMessageRequests();
  }

  Future<void> loadCurrentUser() async {
    try {
      final response = await profileProvider.getProfile();

      if (response.statusCode == 200 && response.body != null) {
        final body = response.body;
        if (body is Map<String, dynamic>) {
          final data = body['data'] ?? body;
          if (data is Map<String, dynamic>) {
            currentUserId.value = data['id'] ?? 0;
            chatWebSocketService.setCurrentUserId(currentUserId.value);
          }
        }
      }
    } catch (_) {}
  }

  Future<void> loadBlockedUsers() async {
    try {
      final response = await chatBlockProvider.getBlockedUsers();

      if (response.statusCode == 200 && response.body != null) {
        final body = response.body;
        if (body is Map<String, dynamic>) {
          final data = body['data'];
          if (data is Map<String, dynamic>) {
            final blocks = data['blocks'];
            if (blocks is List) {
              final ids = <int>{};
              for (final item in blocks) {
                if (item is Map<String, dynamic>) {
                  ids.add(item['blocked_user'] ?? 0);
                }
              }
              blockedUserIds.assignAll(ids.where((e) => e != 0));
            }
          }
        }
      }
    } catch (_) {}
  }

  Future<void> loadChatList() async {
    isLoadingChats.value = true;
    await connectChatListUsecase();

    _chatListSub?.cancel();
    _chatListSub = chatRepository.chatRoomsStream.listen((event) {
      chatRooms.assignAll(event);
      if (selectedRoom.value != null) {
        final room = event.firstWhereOrNull(
              (e) => e.roomUuid == selectedRoom.value!.roomUuid,
        );
        if (room != null) {
          selectedRoom.value = room;
        }
      }
      isLoadingChats.value = false;
    });
  }

  Future<void> loadMessageRequests() async {
    _requestsSub?.cancel();

    _requestsSub = messageRequestWebSocketService.requestsStream.listen((event) {
      messageRequests.assignAll(event);
      messageRequests.refresh();

      debugPrint('Message requests updated: ${messageRequests.length}');
    });

    await messageRequestWebSocketService.connect();
  }

  Future<bool> requestGalleryPermission() async {
    final permission = await PhotoManager.requestPermissionExtend();
    return permission.hasAccess;
  }

  Future<void> prepareGallerySheet() async {
    isLoadingGallery.value = true;
    isLoadingMoreGallery.value = false;
    galleryPage.value = 0;
    hasMoreGalleryImages.value = true;

    galleryAssets.clear();

    try {
      final hasAccess = await requestGalleryPermission();
      if (!hasAccess) {
        isLoadingGallery.value = false;
        await PhotoManager.openSetting();
        return;
      }

      final recentAlbums = await PhotoManager.getAssetPathList(
        type: RequestType.image,
        hasAll: true,
        onlyAll: true,
      ).timeout(
        const Duration(seconds: 4),
        onTimeout: () => <AssetPathEntity>[],
      );

      if (recentAlbums.isNotEmpty) {
        selectedAlbum.value = recentAlbums.first;
        galleryAlbums.assignAll(recentAlbums);
        await loadInitialImagesFromAlbum(recentAlbums.first);
      }

      Future.microtask(() async {
        try {
          final allAlbums = await PhotoManager.getAssetPathList(
            type: RequestType.image,
            hasAll: true,
            onlyAll: false,
          ).timeout(
            const Duration(seconds: 6),
            onTimeout: () => <AssetPathEntity>[],
          );

          if (allAlbums.isNotEmpty) {
            galleryAlbums.assignAll(
              _mergeAlbumsKeepingRecentFirst(
                recentAlbums: recentAlbums,
                allAlbums: allAlbums,
              ),
            );
          }
        } catch (_) {}
      });
    } catch (e) {
      debugPrint('prepareGallerySheet error: $e');
    } finally {
      isLoadingGallery.value = false;
    }
  }

  Future<void> loadInitialImagesFromAlbum(AssetPathEntity album) async {
    try {
      selectedAlbum.value = album;
      galleryPage.value = 0;
      hasMoreGalleryImages.value = true;

      final cached = _albumAssetsCache[album.id];
      if (cached != null && cached.isNotEmpty) {
        galleryAssets.assignAll(cached);
        final total = _albumTotalCache[album.id] ?? cached.length;
        hasMoreGalleryImages.value = cached.length < total;
        return;
      }

      final total = await album.assetCountAsync;
      _albumTotalCache[album.id] = total;

      if (total <= 0) {
        galleryAssets.clear();
        hasMoreGalleryImages.value = false;
        return;
      }

      final end = total;
      final start = (end - galleryPageSize).clamp(0, end);

      final assets = await album.getAssetListRange(
        start: start,
        end: end,
      );

      final latestFirst = assets.reversed.toList();

      galleryAssets.assignAll(latestFirst);
      _albumAssetsCache[album.id] = List<AssetEntity>.from(latestFirst);
      hasMoreGalleryImages.value = start > 0;
    } catch (e) {
      debugPrint('loadInitialImagesFromAlbum error: $e');
      galleryAssets.clear();
      hasMoreGalleryImages.value = false;
    }
  }

  List<AssetPathEntity> _mergeAlbumsKeepingRecentFirst({
    required List<AssetPathEntity> recentAlbums,
    required List<AssetPathEntity> allAlbums,
  }) {
    final result = <AssetPathEntity>[];
    final seen = <String>{};

    for (final album in [...recentAlbums, ...allAlbums]) {
      if (seen.add(album.id)) {
        result.add(album);
      }
    }

    return result;
  }

  Future<void> loadImagesFromAlbum(AssetPathEntity album) async {
    isLoadingGallery.value = true;
    try {
      await loadInitialImagesFromAlbum(album);
    } finally {
      isLoadingGallery.value = false;
    }
  }

  Future<void> loadMoreImagesFromSelectedAlbum() async {
    final album = selectedAlbum.value;
    if (album == null) return;
    if (isLoadingMoreGallery.value || !hasMoreGalleryImages.value) return;

    try {
      isLoadingMoreGallery.value = true;

      final total = _albumTotalCache[album.id] ?? await album.assetCountAsync;
      _albumTotalCache[album.id] = total;

      final alreadyLoaded = galleryAssets.length;
      final end = (total - alreadyLoaded).clamp(0, total);
      final start = (end - galleryPageSize).clamp(0, end);

      if (end <= 0 || start == end) {
        hasMoreGalleryImages.value = false;
        return;
      }

      final assets = await album.getAssetListRange(
        start: start,
        end: end,
      );

      final latestFirstChunk = assets.reversed.toList();

      final updated = [...galleryAssets, ...latestFirstChunk];
      galleryAssets.assignAll(updated);
      _albumAssetsCache[album.id] = List<AssetEntity>.from(updated);

      hasMoreGalleryImages.value = start > 0;
    } catch (e) {
      debugPrint('loadMoreImagesFromSelectedAlbum error: $e');
    } finally {
      isLoadingMoreGallery.value = false;
    }
  }

  Future<void> selectGalleryAsset(AssetEntity asset) async {
    final file = await asset.file;
    if (file == null) return;

    selectedGalleryAsset.value = asset;
    await selectImageFile(file);
  }

  Future<void> selectImageFile(File file) async {
    final bytes = await file.readAsBytes();
    final mimeType = lookupMimeType(file.path) ?? 'image/jpeg';
    final base64Data = base64Encode(bytes);

    selectedImageFile.value = file;
    selectedImageDataUrl.value = 'data:$mimeType;base64,$base64Data';
  }

  Future<void> openCameraAndEdit() async {
    isOpeningCamera.value = true;

    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 95,
      );

      if (picked == null) {
        isOpeningCamera.value = false;
        return;
      }

      final cropped = await ImageCropper().cropImage(
        sourcePath: picked.path,
        compressFormat: ImageCompressFormat.jpg,
        compressQuality: 95,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Edit Image',
            lockAspectRatio: false,
            hideBottomControls: false,
          ),
          IOSUiSettings(
            title: 'Edit Image',
            aspectRatioLockEnabled: false,
            resetAspectRatioEnabled: true,
          ),
        ],
      );

      if (cropped == null) {
        isOpeningCamera.value = false;
        return;
      }

      selectedGalleryAsset.value = null;
      await selectImageFile(File(cropped.path));
    } finally {
      isOpeningCamera.value = false;
    }
  }

  void clearSelectedImage() {
    selectedGalleryAsset.value = null;
    selectedImageFile.value = null;
    selectedImageDataUrl.value = null;
  }

  String buildChatSubtitle({
    required ChatRoomEntity room,
    required String otherUserName,
  }) {
    final lastMessage = room.lastMessage;
    if (lastMessage == null) return '';

    final isMine = lastMessage.sender == currentUserId.value;
    final hasImage = (lastMessage.fullImage ?? '').trim().isNotEmpty;
    final hasText = lastMessage.content.trim().isNotEmpty;

    if (hasImage && !hasText) {
      if (isMine) return 'You sent an image';
      return '$otherUserName sent an image';
    }

    if (isMine && hasText) {
      return 'You: ${lastMessage.content}';
    }

    return lastMessage.content;
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  int _getOtherUserIdForCurrentChat() {
    final room = selectedRoom.value;

    if (room != null) {
      final other = room.members.firstWhereOrNull(
            (e) => e.user != currentUserId.value,
      );

      return other?.user ?? 0;
    }

    final request = selectedMessageRequest.value;
    if (request != null) {
      return request.sender;
    }

    return draftReceiverId.value ?? 0;
  }

  void _handleRoomMetaEvent(Map<String, dynamic> event) {
    if (event['type'] != 'user_status_changed') return;

    final eventUserId = _toInt(event['user_id']);
    final otherUserId = _getOtherUserIdForCurrentChat();

    // ✅ Very important:
    // Only update status if the event belongs to the other user.
    // My own active/offline event must not change other user's status.
    if (eventUserId == 0 || otherUserId == 0 || eventUserId != otherUserId) {
      return;
    }

    final isActive = event['is_active'] == true;
    otherUserStatus.value = isActive ? 'Active now' : 'Offline';
  }

  Future<void> openChat(ChatRoomEntity room) async {
    if (currentUserId.value == 0) {
      await loadCurrentUser();
    }

    selectedRoom.value = room;
    selectedMessageRequest.value = null;
    _markRoomAsReadLocally(room.roomUuid);
    unreadDividerMessageId.value = -1;
    isLoadingMessages.value = true;

    final otherMember = room.members.firstWhereOrNull(
          (e) => e.user != currentUserId.value,
    );
    syncBlockedStateForUser(otherMember?.user ?? 0);

    await connectChatRoomUsecase(room.roomUuid);

    _messagesSub?.cancel();
    _messagesSub = chatRepository.messagesStream(room.roomUuid).listen((event) {
      messages.assignAll(event);
      _resolveUnreadDivider(selectedRoom.value ?? room);
      isLoadingMessages.value = false;
      _scrollToBottomDelayed();
    });

    _metaSub?.cancel();
    _metaSub = chatRepository.roomMetaStream(room.roomUuid).listen(_handleRoomMetaEvent);
  }

  Future<void> openMessageRequest(MessageRequestModel request) async {
    selectedMessageRequest.value = request;
    selectedRoom.value = null;
    syncBlockedStateForUser(request.sender);
    isLoadingMessages.value = true;
    unreadDividerMessageId.value = -1;

    await connectChatRoomUsecase(request.chatRoomUuid);

    _messagesSub?.cancel();
    _messagesSub =
        chatRepository.messagesStream(request.chatRoomUuid).listen((event) {
          messages.assignAll(event);
          isLoadingMessages.value = false;
          _scrollToBottomDelayed();
        });

    _metaSub?.cancel();
    _metaSub = chatRepository
        .roomMetaStream(request.chatRoomUuid)
        .listen(_handleRoomMetaEvent);
  }

  Future<bool> acceptCurrentMessageRequest() async {
    final request = selectedMessageRequest.value;
    if (request == null) return false;

    isAcceptingRequest.value = true;

    try {
      final response =
      await messageRequestProvider.acceptMessageRequest(request.id);

      if (response.statusCode == 200 || response.statusCode == 201) {
        messageRequests.removeWhere((e) => e.id == request.id);
        messageRequests.refresh();

        // ✅ IMPORTANT:
        // ChatScreen room na pele ei draft info diye name/image show korbe
        draftReceiverId.value = request.sender;
        draftReceiverName.value = request.senderData.name;
        draftReceiverUsername.value = request.senderData.username;
        draftReceiverImage.value = request.senderData.fullImage ?? '';
        draftRoomUuid.value = request.chatRoomUuid;

        // ✅ This is now a normal chat, not initial request mode
        isInitialMessageRequestMode.value = false;
        selectedMessageRequest.value = null;
        selectedRoom.value = null;

        messages.clear();
        unreadDividerMessageId.value = -1;
        otherUserStatus.value = 'Offline';
        syncBlockedStateForUser(request.sender);

        // ✅ Connect directly with accepted request room uuid
        // Do not wait for chat list room object here
        await connectChatRoomUsecase(request.chatRoomUuid);

        _messagesSub?.cancel();
        _messagesSub =
            chatRepository.messagesStream(request.chatRoomUuid).listen((event) {
              messages.assignAll(event);
              isLoadingMessages.value = false;
              _scrollToBottomDelayed();
            });

        _metaSub?.cancel();
        _metaSub = chatRepository
            .roomMetaStream(request.chatRoomUuid)
            .listen(_handleRoomMetaEvent);

        // ✅ Refresh chat list in background
        // If room comes later, selectedRoom will be updated safely
        await loadChatList();

        final room = chatRooms.firstWhereOrNull(
              (e) => e.roomUuid == request.chatRoomUuid,
        );

        if (room != null) {
          selectedRoom.value = room;
          _markRoomAsReadLocally(room.roomUuid);
        }

        isAcceptingRequest.value = false;
        return true;
      }
    } catch (e) {
      debugPrint('Accept message request error: $e');
    }

    isAcceptingRequest.value = false;
    return false;
  }

  Future<void> sendCurrentMessage() async {
    final text = messageTextController.text.trim();
    final imageDataUrl = selectedImageDataUrl.value;

    final hasImage = imageDataUrl != null && imageDataUrl.isNotEmpty;
    final hasText = text.isNotEmpty;

    if (!hasImage && !hasText) return;

    // First ever message -> create request first, then send same message by websocket
    if (isInitialMessageRequestMode.value) {
      final receiverId = draftReceiverId.value;
      if (receiverId == null || receiverId == 0) return;

      // provided request API contract is text-only
      if (!hasText) return;

      isSendingInitialMessageRequest.value = true;

      try {
        final response = await messageRequestSendProvider.sendMessageRequest(
          receiverId: receiverId,
          message: text,
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          final body = response.body;
          String roomUuid = '';

          if (body is Map<String, dynamic>) {
            final data = body['data'];
            if (data is Map<String, dynamic>) {
              roomUuid = data['chat_room_uuid'] ?? '';
            }
          }

          if (roomUuid.isEmpty) {
            isSendingInitialMessageRequest.value = false;
            return;
          }

          draftRoomUuid.value = roomUuid;

          // connect to the newly created room first
          await connectChatRoomUsecase(roomUuid);

          _messagesSub?.cancel();
          _messagesSub = chatRepository.messagesStream(roomUuid).listen((event) {
            messages.assignAll(event);
            isLoadingMessages.value = false;
            _scrollToBottomDelayed();
          });

          _metaSub?.cancel();
          _metaSub = chatRepository.roomMetaStream(roomUuid).listen(_handleRoomMetaEvent);

          // Now send the same first message through websocket
          await sendChatMessageUsecase(
            roomUuid: roomUuid,
            content: text,
            messageType: 'text',
            image: null,
            replyTo: null,
          );

          // room is now normal chat from this point
          isInitialMessageRequestMode.value = false;
          messageTextController.clear();
          clearReplyMessage();
          clearSelectedImage();

          await loadChatList();

          final room = chatRooms.firstWhereOrNull(
                (e) => e.roomUuid == roomUuid,
          );

          if (room != null) {
            selectedRoom.value = room;
          }
        }
      } catch (_) {
      } finally {
        isSendingInitialMessageRequest.value = false;
      }

      return;
    }

    final room = selectedRoom.value;
    final request = selectedMessageRequest.value;

    final roomUuid = room?.roomUuid ??
        (draftRoomUuid.value.isNotEmpty
            ? draftRoomUuid.value
            : (request?.chatRoomUuid ?? ''));

    if (roomUuid.isEmpty) {
      debugPrint('Cannot send message: roomUuid is empty');
      return;
    }

    await sendChatMessageUsecase(
      roomUuid: roomUuid,
      content: text,
      messageType: hasImage ? 'image' : 'text',
      image: imageDataUrl,
      replyTo: replyMessage.value?.id,
    );

    messageTextController.clear();
    clearReplyMessage();
    clearSelectedImage();

    if (room != null) {
      _markRoomAsReadLocally(room.roomUuid);
    }

    unreadDividerMessageId.value = -1;
    _scrollToBottomDelayed();
  }

  void setReplyMessage(ChatMessageEntity message) {
    replyMessage.value = message;
  }

  void clearReplyMessage() {
    replyMessage.value = null;
  }

  bool isMine(ChatMessageEntity message) {
    return message.sender == currentUserId.value;
  }

  bool shouldShowTimeSeparator(
      ChatMessageEntity current,
      ChatMessageEntity? previous,
      ) {
    if (previous == null) return true;
    return current.createdAt.difference(previous.createdAt).inMinutes >= 20;
  }

  bool shouldShowDateSeparator(
      ChatMessageEntity current,
      ChatMessageEntity? previous,
      ) {
    if (previous == null) return true;
    final a = current.createdAt.toLocal();
    final b = previous.createdAt.toLocal();
    return a.year != b.year || a.month != b.month || a.day != b.day;
  }

  String getSeenStatus() {
    final room = selectedRoom.value;
    if (room == null) return '';
    final status = room.readInfo.status.toLowerCase();
    if (status == 'read') return 'Seen';
    return 'Sent';
  }

  void _resolveUnreadDivider(ChatRoomEntity room) {
    final unreadCount = room.readInfo.unreadCount;
    if (unreadCount <= 0 || messages.isEmpty) {
      unreadDividerMessageId.value = -1;
      return;
    }

    final index = messages.length - unreadCount;
    if (index >= 0 && index < messages.length) {
      unreadDividerMessageId.value = messages[index].id;
    }
  }

  void _markRoomAsReadLocally(String roomUuid) {
    final index = chatRooms.indexWhere((e) => e.roomUuid == roomUuid);
    if (index == -1) return;

    final room = chatRooms[index];

    final updatedRoom = ChatRoomModel(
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
      readInfo: const ChatReadInfoModel(
        unreadCount: 0,
        status: 'read',
      ),
    );

    chatRooms[index] = updatedRoom;

    if (selectedRoom.value?.roomUuid == roomUuid) {
      selectedRoom.value = updatedRoom;
    }

    chatRooms.refresh();
  }

  void _scrollToBottomDelayed() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (chatScrollController.hasClients) {
        // During a request→chat route transition both screens can briefly
        // share this controller; scroll the most recently attached view.
        final position = chatScrollController.positions.last;
        position.animateTo(
          position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void onSearchChanged(String value) {
    _searchDebounce?.cancel();

    if (value.trim().isEmpty) {
      searchedMessages.clear();
      isSearchingMessages.value = false;
      return;
    }

    _searchDebounce = Timer(
      const Duration(milliseconds: 350),
          () => searchMessages(value),
    );
  }

  Future<void> searchMessages(String query) async {
    final q = query.trim();

    if (q.isEmpty) {
      searchedMessages.clear();
      isSearchingMessages.value = false;
      return;
    }

    isSearchingMessages.value = true;

    try {
      final result = await searchChatMessagesUsecase(q);

      if (searchTextController.text.trim() != q) return;

      searchedMessages.assignAll(result);
    } catch (_) {
      searchedMessages.clear();
    } finally {
      if (searchTextController.text.trim() == q) {
        isSearchingMessages.value = false;
      }
    }
  }

  void clearSearch() {
    _searchDebounce?.cancel();
    searchTextController.clear();
    searchedMessages.clear();
    isSearchingMessages.value = false;
  }

  String getSearchResultName(ChatMessageEntity message) {
    final isMine = message.sender == currentUserId.value;
    return isMine ? (message.receiverInfo?.name ?? '') : message.senderInfo.name;
  }

  String? getSearchResultImage(ChatMessageEntity message) {
    final isMine = message.sender == currentUserId.value;
    return isMine ? message.receiverInfo?.fullImage : message.senderInfo.fullImage;
  }

  String buildSearchResultSubtitle(ChatMessageEntity message) {
    final otherName = getSearchResultName(message);
    final isMine = message.sender == currentUserId.value;
    final hasImage = (message.fullImage ?? '').trim().isNotEmpty;
    final hasText = message.content.trim().isNotEmpty;

    if (hasImage && !hasText) {
      if (isMine) return 'You sent an image';
      return '$otherName sent an image';
    }

    if (hasImage && hasText) {
      return isMine ? 'You: ${message.content}' : message.content;
    }

    return hasText ? message.content : '';
  }

  Future<void> openChatFromSearch(ChatMessageEntity message) async {
    ChatRoomEntity? room = chatRooms.firstWhereOrNull(
          (e) => e.roomUuid == message.chatRoomUuid,
    );

    if (room == null) {
      await loadChatList();
      room = chatRooms.firstWhereOrNull(
            (e) => e.roomUuid == message.chatRoomUuid,
      );
    }

    if (room == null) return;

    pendingScrollMessageId.value = message.id;
    await openChat(room);
  }

  void clearPendingScrollMessage() {
    pendingScrollMessageId.value = 0;
  }

  void flashHighlightedMessage(int id) {
    highlightedMessageId.value = id;
    Future.delayed(const Duration(seconds: 2), () {
      if (highlightedMessageId.value == id) {
        highlightedMessageId.value = 0;
      }
    });
  }

  int getCurrentChatOtherUserId() {
    final room = selectedRoom.value;
    if (room == null) return blockedUserId.value;
    final other = room.members.firstWhereOrNull(
          (e) => e.user != currentUserId.value,
    );
    return other?.user ?? blockedUserId.value;
  }

  String getCurrentChatOtherUserName() {
    final room = selectedRoom.value;
    if (room != null) {
      final other = room.members.firstWhereOrNull(
            (e) => e.user != currentUserId.value,
      );
      return other?.userData.name ?? '';
    }

    final request = selectedMessageRequest.value;
    return request?.senderData.name ?? '';
  }

  /// Human-readable result of the last block/unblock/delete action,
  /// shown by the chat screen as a snackbar.
  final RxString chatActionMessage = ''.obs;

  String _responseMessage(Response<dynamic> response, String fallback) {
    final body = response.body;
    if (body is Map && body['message'] is String) {
      final msg = (body['message'] as String).trim();
      if (msg.isNotEmpty) return msg;
    }
    if (response.statusCode == null) {
      return 'Could not connect to the server. Please try again.';
    }
    return fallback;
  }

  int _currentChatUserIdForAction() {
    final fromRoom = getCurrentChatOtherUserId();
    if (fromRoom != 0) return fromRoom;
    return draftReceiverId.value ?? 0;
  }

  Future<bool> blockCurrentChatUser() => blockUser(_currentChatUserIdForAction());

  Future<bool> unblockCurrentChatUser() => unblockUser(_currentChatUserIdForAction());

  /// Blocks [userId] (any user, not only the open chat's).
  Future<bool> blockUser(int userId) async {
    if (userId == 0 || isBlockingUser.value) return false;

    isBlockingUser.value = true;
    try {
      final response = await chatBlockProvider.blockUser(userId);
      final ok = response.statusCode == 200 || response.statusCode == 201;
      final alreadyBlocked = response.statusCode == 400 &&
          _responseMessage(response, '').toLowerCase().contains('already blocked');

      if (ok || alreadyBlocked) {
        blockedUserIds.add(userId);
        _syncCurrentChatBlock(userId, true);
        chatActionMessage.value = 'User blocked successfully';
        return true;
      }
      chatActionMessage.value =
          _responseMessage(response, 'Failed to block user');
    } catch (_) {
      chatActionMessage.value = 'Failed to block user';
    } finally {
      isBlockingUser.value = false;
    }
    return false;
  }

  /// Unblocks [userId] (any user, not only the open chat's).
  Future<bool> unblockUser(int userId) async {
    if (userId == 0 || isBlockingUser.value) return false;

    isBlockingUser.value = true;
    try {
      final response = await chatBlockProvider.unblockUser(userId);

      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 404) {
        // 404: no block exists on the server, so the user is already unblocked.
        blockedUserIds.remove(userId);
        _syncCurrentChatBlock(userId, false);
        chatActionMessage.value = 'User unblocked successfully';
        return true;
      }
      chatActionMessage.value =
          _responseMessage(response, 'Failed to unblock user');
    } catch (_) {
      chatActionMessage.value = 'Failed to unblock user';
    } finally {
      isBlockingUser.value = false;
    }
    return false;
  }

  /// Blocks or unblocks [userId] depending on its current state.
  Future<bool> toggleBlockForUser(int userId) =>
      blockedUserIds.contains(userId) ? unblockUser(userId) : blockUser(userId);

  // Keeps the open chat's blocked banner right when its user changes state.
  void _syncCurrentChatBlock(int userId, bool blocked) {
    if (_currentChatUserIdForAction() == userId) {
      blockedUserId.value = userId;
      isCurrentChatBlocked.value = blocked;
    }
  }

  void syncBlockedStateForUser(int userId) {
    blockedUserId.value = userId;
    isCurrentChatBlocked.value = blockedUserIds.contains(userId);
  }

  Future<void> deleteMessage(ChatMessageEntity message) async {
    final room = selectedRoom.value;
    if (room == null) return;

    isDeletingMessage.value = true;

    try {
      await deleteChatMessageUsecase(
        roomUuid: room.roomUuid,
        messageId: message.id,
      );

      messages.removeWhere((e) => e.id == message.id);
      messages.refresh();

      if (replyMessage.value?.id == message.id) {
        clearReplyMessage();
      }
    } catch (_) {
    } finally {
      isDeletingMessage.value = false;
    }
  }

  /// The open conversation's room: the selected room, or (for a chat opened
  /// from an accepted request) the room in the chat list with the draft uuid.
  ChatRoomEntity? _currentRoomForAction() {
    final selected = selectedRoom.value;
    if (selected != null) return selected;
    final uuid = draftRoomUuid.value;
    if (uuid.isEmpty) return null;
    return chatRooms.firstWhereOrNull((e) => e.roomUuid == uuid);
  }

  Future<bool> deleteCurrentChat() async {
    if (isDeletingChat.value) return false;

    final room = _currentRoomForAction();
    if (room == null) {
      chatActionMessage.value =
          'This chat is still loading. Please try again in a moment.';
      return false;
    }

    isDeletingChat.value = true;
    try {
      final response = await chatDeleteProvider.deleteChat(room.id);

      if (response.statusCode == 200 ||
          response.statusCode == 204 ||
          response.statusCode == 404) {
        // 404: already gone on the server; drop it locally too.
        chatRooms.removeWhere((e) => e.id == room.id);
        chatRooms.refresh();

        selectedRoom.value = null;
        messages.clear();
        clearReplyMessage();
        clearSelectedImage();
        clearDraftConversation();
        unreadDividerMessageId.value = -1;
        pendingScrollMessageId.value = 0;
        highlightedMessageId.value = 0;

        chatActionMessage.value = 'Chat deleted';
        return true;
      }
      chatActionMessage.value =
          _responseMessage(response, 'Failed to delete chat');
    } catch (_) {
      chatActionMessage.value = 'Failed to delete chat';
    } finally {
      isDeletingChat.value = false;
    }
    return false;
  }

  void clearDraftConversation() {
    draftReceiverId.value = null;
    draftReceiverName.value = '';
    draftReceiverUsername.value = '';
    draftReceiverImage.value = '';
    draftRoomUuid.value = '';
    isInitialMessageRequestMode.value = false;
  }

  void prepareDraftConversation({
    required int receiverId,
    required String name,
    required String username,
    required String image,
    String roomUuid = '',
    bool isInitialRequestMode = true,
  }) {
    selectedRoom.value = null;
    selectedMessageRequest.value = null;
    messages.clear();
    unreadDividerMessageId.value = -1;
    otherUserStatus.value = 'Offline';

    draftReceiverId.value = receiverId;
    draftReceiverName.value = name;
    draftReceiverUsername.value = username;
    draftReceiverImage.value = image;
    draftRoomUuid.value = roomUuid;
    isInitialMessageRequestMode.value = isInitialRequestMode;
  }

  Future<ProfileMessageOpenType> openConversationFromProfile({
    required int userId,
    required String name,
    required String username,
    required String image,
  }) async {
    if (currentUserId.value == 0) {
      await loadCurrentUser();
    }

    // Case 2: incoming pending message request exists
    final request = messageRequests.firstWhereOrNull(
          (e) => e.sender == userId && e.status.toLowerCase() == 'pending',
    );

    if (request != null) {
      clearDraftConversation();
      await openMessageRequest(request);
      return ProfileMessageOpenType.messageRequest;
    }

    // Case 3 / Case 1 with pre-created empty room
    final room = chatRooms.firstWhereOrNull(
          (r) => r.members.any((m) => m.user == userId),
    );

    if (room != null) {
      prepareDraftConversation(
        receiverId: userId,
        name: name,
        username: username,
        image: image,
        roomUuid: room.roomUuid,
        isInitialRequestMode: room.lastMessage == null,
      );

      await openChat(room);
      return ProfileMessageOpenType.chat;
    }

    // Case 1: no previous chat at all
    prepareDraftConversation(
      receiverId: userId,
      name: name,
      username: username,
      image: image,
      isInitialRequestMode: true,
    );

    return ProfileMessageOpenType.newDraft;
  }

  Future<bool> rejectAndDeleteMessageRequestById(int requestId) async {
    isDeletingRequest.value = true;

    try {
      final rejectResponse =
      await messageRequestActionProvider.rejectMessageRequest(requestId);

      if (rejectResponse.statusCode != 200 && rejectResponse.statusCode != 201) {
        isDeletingRequest.value = false;
        return false;
      }

      final deleteResponse =
      await messageRequestActionProvider.deleteMessageRequest(requestId);

      if (deleteResponse.statusCode == 200 ||
          deleteResponse.statusCode == 204) {
        removeMessageRequestById(requestId);

        messages.clear();
        unreadDividerMessageId.value = -1;

        isDeletingRequest.value = false;
        return true;
      }
    } catch (_) {}

    isDeletingRequest.value = false;
    return false;
  }

  void removeMessageRequestById(int requestId) {
    messageRequests.removeWhere((e) => e.id == requestId);
    messageRequests.refresh();

    if (selectedMessageRequest.value?.id == requestId) {
      selectedMessageRequest.value = null;
    }
  }

  @override
  void onClose() {
    _chatListSub?.cancel();
    _messagesSub?.cancel();
    _metaSub?.cancel();
    _requestsSub?.cancel();
    messageTextController.dispose();
    chatScrollController.dispose();
    _searchDebounce?.cancel();
    searchTextController.dispose();
    super.onClose();
  }
}