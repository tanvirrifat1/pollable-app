import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:get/get.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../domain/entities/create_poll/create_poll_entity.dart';
import '../../../domain/entities/create_poll/poll_insights_entity.dart';
import '../../../domain/entities/create_poll/poll_topic_entity.dart';
import '../../../domain/entities/create_poll/tag_user_entity.dart';
import '../../../domain/usecases/create_poll_usecase.dart';
import '../../../domain/usecases/create_tag_usecases.dart';
import '../../../domain/usecases/get_poll_insights_usecase.dart';
import '../../../domain/usecases/get_poll_topics_usecase.dart';
import '../../../domain/usecases/get_shared_poll_details_usecase.dart';
import '../../../domain/usecases/search_tag_users_usecase.dart';
import '../../../domain/usecases/update_poll_usecase.dart';
import '../../home/home.dart';

enum CreatePollType {
  textOnly,
  singleImage,
  imagePerOption,
}

class CreatePollOptionInput {
  /// Server id when editing an existing poll; null for a new option.
  final int? id;
  String title;
  String? image;

  CreatePollOptionInput({
    this.id,
    this.title = '',
    this.image,
  });
}

class CreatePollController extends GetxController {
  final CreatePollUsecase createPollUsecase;
  final CreateTagUsecase createTagUsecase;
  final GetPollTopicsUsecase getPollTopicsUsecase;
  final SearchTagUsersUsecase searchTagUsersUsecase;
  final GetPollInsightsUsecase getPollInsightsUsecase;
  final UpdatePollUsecase updatePollUsecase;

  CreatePollController(
      this.createPollUsecase,
      this.updatePollUsecase,
      this.createTagUsecase,
      this.getPollTopicsUsecase,
      this.searchTagUsersUsecase,
      this.getPollInsightsUsecase,
      );

  CreatePollType selectedType = CreatePollType.textOnly;
  String title = '';
  String? image;
  List<CreatePollOptionInput> options = [
    CreatePollOptionInput(),
    CreatePollOptionInput(),
  ];

  bool expiresInDays = false;
  int expireDays = 0;

  List<PollTopicEntity> availableTopics = [];
  List<PollTopicEntity> selectedTopics = [];

  List<TagUserEntity> availableUsers = [];
  List<TagUserEntity> selectedUsers = [];

  String privacyUiValue = 'Everyone';
  bool allowComments = false;
  bool isAnonymous = false;

  bool isTopicsLoading = false;
  bool isUsersLoading = false;
  bool isSubmitting = false;
  bool isInsightsLoading = false;

  String topicsError = '';
  String usersError = '';
  String submitError = '';
  String insightsError = '';

  CreatePollEntity? createdPoll;
  PollInsightsEntity? pollInsights;

  Timer? _searchDebounce;

  final RxList<AssetPathEntity> galleryAlbums = <AssetPathEntity>[].obs;
  final Rxn<AssetPathEntity> selectedAlbum = Rxn<AssetPathEntity>();
  final RxList<AssetEntity> galleryAssets = <AssetEntity>[].obs;
  final Rxn<AssetEntity> selectedGalleryAsset = Rxn<AssetEntity>();

  final Rxn<File> selectedImageFile = Rxn<File>();
  final RxnString selectedImageDataUrl = RxnString();

  final RxBool isLoadingGallery = false.obs;
  final RxBool isOpeningCamera = false.obs;
  final RxBool isLoadingMoreGallery = false.obs;
  final RxBool hasMoreGalleryImages = true.obs;
  final RxInt galleryPage = 0.obs;

  static const int galleryPageSize = 60;

  final Map<String, List<AssetEntity>> _albumAssetsCache = {};
  final Map<String, int> _albumTotalCache = {};

  final ImagePicker _imagePicker = ImagePicker();

  int? pickingOptionIndex;

  bool isEditMode = false;
  bool isEditingDraft = false;
  int? editingPollId;

  /// Set by the edit screens so the duration field updates when the
  /// published poll's duration arrives from the server.
  void Function(int days)? onEditDurationLoaded;

  void setPollType(CreatePollType type) {
    selectedType = type;
    update();
  }

  void setTitle(String value) {
    title = value;
    update();
  }

  void setImage(String? value) {
    image = value;
    update();
  }

  void setOptions(List<CreatePollOptionInput> value) {
    options = value;
    update();
  }

  void setExpiry({
    required bool expiresInDaysValue,
    required int expireDaysValue,
  }) {
    expiresInDays = expiresInDaysValue;
    expireDays = expireDaysValue;
    update();
  }

  void setPrivacyFromUi(String value) {
    privacyUiValue = value;
    update();
  }

  void setAllowComments(bool value) {
    allowComments = value;
    update();
  }

  void setAnonymous(bool value) {
    isAnonymous = value;
    update();
  }

  void toggleTopic(PollTopicEntity topic) {
    final exists = selectedTopics.any((e) => e.id == topic.id);

    if (exists) {
      selectedTopics.removeWhere((e) => e.id == topic.id);
    } else {
      if (selectedTopics.length < 3) {
        selectedTopics.add(topic);
      }
    }
    update();
  }

  void removeSelectedTopic(PollTopicEntity topic) {
    selectedTopics.removeWhere((e) => e.id == topic.id);
    update();
  }

  void toggleUser(TagUserEntity user) {
    final exists = selectedUsers.any((e) => e.id == user.id);

    if (exists) {
      selectedUsers.removeWhere((e) => e.id == user.id);
    } else {
      selectedUsers.add(user);
    }
    update();
  }

  bool isUserSelected(TagUserEntity user) {
    return selectedUsers.any((e) => e.id == user.id);
  }

  String get privacyApiValue {
    switch (privacyUiValue) {
      case 'Everyone':
        return 'everyone';
      case 'Only Following':
        return 'only_following';
      case 'Link Only':
        return 'link_only';
      case 'Only me':
        return 'only_me';
      default:
        return 'everyone';
    }
  }

  String _privacyUiFromApi(String? value) {
    switch ((value ?? '').trim()) {
      case 'everyone':
        return 'Everyone';
      case 'only_following':
      case 'following':
        return 'Only Following';
      case 'link_only':
        return 'Link Only';
      case 'only_me':
        return 'Only me';
      default:
        return 'Everyone';
    }
  }

  String buildEditableTitleWithTags({
    required String question,
    required List<String> tags,
  }) {
    final cleanQuestion = question.trim();
    final cleanTags = tags
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .map((e) => e.startsWith('#') ? e : '#$e')
        .join(' ');

    if (cleanTags.isEmpty) return cleanQuestion;
    if (cleanQuestion.isEmpty) return cleanTags;

    return '$cleanQuestion\n\n$cleanTags';
  }

  void resetForm() {
    isEditMode = false;
    isEditingDraft = false;
    editingPollId = null;
    selectedType = CreatePollType.textOnly;
    title = '';
    image = null;
    options = [
      CreatePollOptionInput(),
      CreatePollOptionInput(),
    ];
    expiresInDays = false;
    expireDays = 0;
    selectedTopics = [];
    selectedUsers = [];
    privacyUiValue = 'Everyone';
    allowComments = false;
    isAnonymous = false;
    createdPoll = null;
    pollInsights = null;
    submitError = '';
    selectedGalleryAsset.value = null;
    selectedImageFile.value = null;
    selectedImageDataUrl.value = null;
    update();
  }

  void resetState() {
    title = '';
    image = null;

    options = [
      CreatePollOptionInput(),
      CreatePollOptionInput(),
    ];

    expiresInDays = false;
    expireDays = 0;

    selectedTopics.clear();
    selectedUsers.clear();

    privacyUiValue = 'Everyone';
    allowComments = false;
    isAnonymous = false;

    isEditMode = false;
    isEditingDraft = false;
    editingPollId = null;

    selectedImageFile.value = null;
    selectedImageDataUrl.value = null;

    update();
  }

  void startEditPoll({
    required PollFeedItem item,
    bool isDraft = false,
  }) {
    isEditMode = true;
    isEditingDraft = isDraft;
    editingPollId = item.id;

    switch (item.pollType) {
      case PollType.text:
        selectedType = CreatePollType.textOnly;
        break;
      case PollType.imageText:
        selectedType = CreatePollType.singleImage;
        break;
      case PollType.image:
        selectedType = CreatePollType.imagePerOption;
        break;
    }

    final tags = item.hashtag
        .split(RegExp(r'\s+'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .map((e) => e.replaceFirst('#', ''))
        .toList();

    title = buildEditableTitleWithTags(
      question: item.question,
      tags: tags,
    );

    image = item.headerImageUrl;
    selectedImageDataUrl.value = item.headerImageUrl;
    selectedImageFile.value = null;
    selectedGalleryAsset.value = null;

    options = item.options.isNotEmpty
        ? item.options
        .map(
          (e) => CreatePollOptionInput(
        id: e.id > 0 ? e.id : null,
        title: e.title,
        image: e.imageUrl,
      ),
    )
        .toList()
        : [
      CreatePollOptionInput(),
      CreatePollOptionInput(),
    ];

    expireDays = 0;
    expiresInDays = false;

    privacyUiValue = _privacyUiFromApi(
      item.privacy,
    );

    allowComments = item.allowComment;
    isAnonymous = item.isAnonymous;

    selectedTopics = item.topics
        .map(
          (e) => PollTopicEntity(
        id: e.id,
        title: e.title,
        image: e.image,
      ),
    )
        .toList();

    selectedUsers = item.taggedPeople
        .map(
          (e) => TagUserEntity(
        id: e.id,
        username: e.username,
        name: e.name,
        phone: e.phone,
        image: e.profileImageUrl,
      ),
    )
        .toList();

    submitError = '';
    update();

    // The feed item has no duration: drafts are filled in by the drafts
    // screen, published polls are read from the server here.
    if (!isDraft) _loadEditDuration(item.id);
  }

  Future<void> _loadEditDuration(int pollId) async {
    if (!Get.isRegistered<GetSharedPollDetailsUsecase>()) return;
    try {
      final details =
          await Get.find<GetSharedPollDetailsUsecase>()(pollId: pollId);
      if (!isEditMode || editingPollId != pollId) return;
      if (details.duration <= 0) return;
      final days = (details.duration / 1440).ceil();
      setExpiry(expiresInDaysValue: true, expireDaysValue: days);
      onEditDurationLoaded?.call(days);
    } catch (_) {}
  }

  int get durationInMinutes {
    if (!expiresInDays) return 0;
    return expireDays * 24 * 60;
  }

  List<String> _extractHashtags(String input) {
    final matches = RegExp(r'(?<!\w)#([A-Za-z0-9_]+)').allMatches(input);

    final tags = matches
        .map((e) => e.group(1)?.trim() ?? '')
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();

    return tags;
  }

  String _extractCleanTitle(String input) {
    var cleaned = input;

    cleaned = cleaned.replaceAll(RegExp(r'(?<!\w)#[A-Za-z0-9_]+'), '');

    cleaned = cleaned
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .join('\n');

    return cleaned.trim();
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

  Future<String> _fileToCompressedDataUrl(File file) async {
    final compressedBytes = await FlutterImageCompress.compressWithFile(
      file.absolute.path,
      minWidth: 1080,
      minHeight: 1080,
      quality: 55,
      format: CompressFormat.jpeg,
    );

    if (compressedBytes == null) {
      throw Exception('Image compression failed');
    }

    final base64Data = base64Encode(compressedBytes);
    return 'data:image/jpeg;base64,$base64Data';
  }

  Future<String?> _networkImageToCompressedDataUrl(String? url) async {
    if (url == null || url.trim().isEmpty) return null;

    final cleanUrl = url.trim();

    if (cleanUrl.startsWith('data:image')) {
      return cleanUrl;
    }

    if (!cleanUrl.startsWith('http')) {
      return cleanUrl;
    }

    final client = HttpClient();

    try {
      final request = await client.getUrl(Uri.parse(cleanUrl));
      final response = await request.close();

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Could not download existing image');
      }

      final bytes = await consolidateHttpClientResponseBytes(response);

      final compressedBytes = await FlutterImageCompress.compressWithList(
        bytes,
        minWidth: 1080,
        minHeight: 1080,
        quality: 55,
        format: CompressFormat.jpeg,
      );

      final base64Data = base64Encode(compressedBytes);
      return 'data:image/jpeg;base64,$base64Data';
    } finally {
      client.close(force: true);
    }
  }

  Future<String?> _prepareImageForSubmit(String? value) async {
    if (value == null || value.trim().isEmpty) return null;

    if (value.startsWith('data:image')) {
      return value;
    }

    if (value.startsWith('http')) {
      return _networkImageToCompressedDataUrl(value);
    }

    return value;
  }

  Future<void> selectImageFile(File file) async {
    final dataUrl = await _fileToCompressedDataUrl(file);

    selectedImageFile.value = file;
    selectedImageDataUrl.value = dataUrl;
    image = dataUrl;

    debugPrint('Compressed image length: ${dataUrl.length}');
    update();
  }

  Future<void> openCameraAndEdit() async {
    isOpeningCamera.value = true;

    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 70,
        maxWidth: 1280,
        maxHeight: 1280,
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
    image = null;
    update();
  }


  void setOptionImage({
    required int index,
    required String? imageDataUrl,
  }) {
    if (index < 0 || index >= options.length) return;

    final updated = List<CreatePollOptionInput>.from(options);
    updated[index] = CreatePollOptionInput(
      id: updated[index].id,
      title: updated[index].title,
      image: imageDataUrl,
    );
    options = updated;
    update();
  }

  void clearOptionImage(int index) {
    if (index < 0 || index >= options.length) return;

    final updated = List<CreatePollOptionInput>.from(options);
    updated[index] = CreatePollOptionInput(
      id: updated[index].id,
      title: updated[index].title,
      image: null,
    );
    options = updated;
    update();
  }

  Future<void> selectGalleryAssetForOption({
    required AssetEntity asset,
    required int index,
  }) async {
    final file = await asset.file;
    if (file == null) return;

    final dataUrl = await _fileToCompressedDataUrl(file);

    setOptionImage(
      index: index,
      imageDataUrl: dataUrl,
    );
  }

  Future<void> openCameraAndEditForOption(int index) async {
    isOpeningCamera.value = true;

    try {
      final picked = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 70,
        maxWidth: 1280,
        maxHeight: 1280,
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

      final file = File(cropped.path);
      final dataUrl = await _fileToCompressedDataUrl(file);

      setOptionImage(
        index: index,
        imageDataUrl: dataUrl,
      );
    } finally {
      isOpeningCamera.value = false;
    }
  }



  Future<void> fetchTopics() async {
    try {
      isTopicsLoading = true;
      topicsError = '';
      update();

      availableTopics = await getPollTopicsUsecase();
    } catch (e) {
      topicsError = e.toString();
    } finally {
      isTopicsLoading = false;
      update();
    }
  }

  Future<void> searchUsers({
    required String query,
  }) async {
    _searchDebounce?.cancel();

    _searchDebounce = Timer(const Duration(milliseconds: 350), () async {
      try {
        isUsersLoading = true;
        usersError = '';
        update();

        final fetchedUsers = await searchTagUsersUsecase(
          search: query,
          page: 1,
          pageSize: 20,
        );

        final merged = <TagUserEntity>[];
        final addedIds = <int>{};

        for (final selected in selectedUsers) {
          if (addedIds.add(selected.id)) {
            merged.add(selected);
          }
        }

        for (final user in fetchedUsers) {
          if (addedIds.add(user.id)) {
            merged.add(user);
          }
        }

        availableUsers = merged;
      } catch (e) {
        usersError = e.toString();
      } finally {
        isUsersLoading = false;
        update();
      }
    });
  }

  Future<bool> saveDraft() async {
    return _submit(isDraft: true);
  }

  Future<bool> publishPoll() async {
    return _submit(isDraft: false);
  }

  Future<bool> _submit({
    required bool isDraft,
  }) async {
    try {
      isSubmitting = true;
      submitError = '';
      update();

      final filteredOptions = <Map<String, dynamic>>[];

      for (final option in options.where((e) => e.title.trim().isNotEmpty)) {
        final existingId = isEditMode ? option.id : null;
        // An existing option whose image is still its server URL is
        // unchanged: send no image so the server keeps it (no re-upload).
        final unchangedImage = existingId != null &&
            (option.image ?? '').startsWith('http');
        final preparedOptionImage =
            unchangedImage ? null : await _prepareImageForSubmit(option.image);

        filteredOptions.add({
          if (existingId != null) "id": existingId,
          "title": option.title.trim(),
          "image": preparedOptionImage,
        });
      }

      // In edit mode an image that is still the server URL is unchanged:
      // send nothing so the server keeps the existing file.
      final mainImageUnchanged =
          isEditMode && (image ?? '').startsWith('http');
      final preparedMainImage =
          mainImageUnchanged ? null : await _prepareImageForSubmit(image);

      final cleanedTitle = _extractCleanTitle(title);
      final extractedTags = _extractHashtags(title);
      final selectedTopicIds = selectedTopics.map((e) => e.id).toList();
      final selectedUserIds = selectedUsers.map((e) => e.id).toList();

      if (cleanedTitle.isEmpty) {
        submitError = 'Please enter a poll title.';
        return false;
      }

      if (filteredOptions.length < 2) {
        submitError = 'Please add at least 2 options.';
        return false;
      }

      if (isEditMode && editingPollId != null) {
        createdPoll = await updatePollUsecase(
          pollId: editingPollId!,
          title: cleanedTitle,
          duration: durationInMinutes,
          allowComment: allowComments,
          privacy: privacyApiValue,
          isAnonymous: isAnonymous,
          isDraft: isDraft,
          options: filteredOptions,
          topics: selectedTopicIds,
          tags: extractedTags,
          taggedPeople: selectedUserIds,
          image: preparedMainImage,
        );

        await _createTagsIfNeeded();
      } else {
        createdPoll = await createPollUsecase(
          title: cleanedTitle,
          duration: durationInMinutes,
          allowComment: allowComments,
          privacy: privacyApiValue,
          isAnonymous: isAnonymous,
          isDraft: isDraft,
          options: filteredOptions,
          topics: selectedTopicIds,
          tags: extractedTags,
          image: preparedMainImage,
        );

        await _createTagsIfNeeded();
      }

      return true;
    } catch (e) {
      submitError = e.toString();
      return false;
    } finally {
      isSubmitting = false;
      update();
    }
  }

  Future<void> _createTagsIfNeeded() async {
    final pollId = createdPoll?.id;
    if (pollId == null || pollId <= 0) return;

    final taggedUserIds = selectedUsers.map((e) => e.id).toList();
    if (taggedUserIds.isEmpty) return;

    final success = await createTagUsecase(
      pollId: pollId,
      userIds: taggedUserIds,
    );

    if (!success) {
      submitError = 'Poll created successfully, but tagging users failed.';
    }
  }

  Future<void> fetchPollInsights() async {
    if (createdPoll?.id == null) return;

    try {
      isInsightsLoading = true;
      insightsError = '';
      update();

      pollInsights = await getPollInsightsUsecase(
        pollId: createdPoll!.id!,
      );
    } catch (e) {
      insightsError = e.toString();
    } finally {
      isInsightsLoading = false;
      update();
    }
  }



  PollFeedItem buildDynamicPollFeedItem() {
    final source = createdPoll;

    final fallbackTitle = _extractCleanTitle(title);
    final fallbackTags = _extractHashtags(title);

    final pollTitle = source?.title.trim().isNotEmpty == true
        ? source!.title.trim()
        : (fallbackTitle.isEmpty ? 'Untitled Poll' : fallbackTitle);

    final pollTags = source != null && source.tags.isNotEmpty
        ? source.tags.map((e) => '#${e.title}').join(' ')
        : fallbackTags.map((e) => '#$e').join(' ');

    final pollTypeRaw = source?.pollType ??
        (() {
          switch (selectedType) {
            case CreatePollType.textOnly:
              return 'text_only';
            case CreatePollType.singleImage:
              return 'single_image';
            case CreatePollType.imagePerOption:
              return 'multiple_images';
          }
        })();

    final optionsSource = source != null && source.options.isNotEmpty
        ? source.options
        .map(
          (e) => PollOption(
        id: e.id,
        title: e.title,
        imageUrl: e.image,
        votes: e.voteCount,
        isChosen: source.myReaction?.votedOptionId == e.id,
      ),
    )
        .toList()
        : options
        .where((e) => e.title.trim().isNotEmpty)
        .toList()
        .asMap()
        .entries
        .map(
          (entry) => PollOption(
        id: entry.key + 1,
        title: entry.value.title.trim(),
        imageUrl: entry.value.image,
        votes: 0,
        isChosen: false,
      ),
    )
        .toList();

    return PollFeedItem(
      id: source?.id ?? editingPollId ?? 0,
      pollType: _mapDynamicPollType(pollTypeRaw, optionsSource),
      isPollOfDay: false,
      userName: source?.userInfo?.name.isNotEmpty == true
          ? source!.userInfo!.name
          : 'Unknown User',
      timeAgo: _timeAgoFromCreatedAt(source?.createdAt),
      question: pollTitle,
      hashtag: pollTags,
      headerImageUrl: source?.imageFullUrl ?? source?.image ?? image,
      profileImageUrl: source?.userInfo?.profileImage,
      options: optionsSource,
      likes: source?.reactCount ?? 0,
      comments: source?.commentCount ?? 0,
      isVoted: source?.myReaction?.isVoted ?? false,
      isReacted: source?.myReaction?.isReacted ?? false,
      isVoteCountNormalized: true,
      isBookmarked: source?.myReaction?.isBookmarked ?? false,
      voteAnonymously: false,
      votePeople: const [],
      reactPeople: const [],
      taggedPeople: selectedUsers
          .map(
            (e) => TaggedPersonItem(
          id: e.id,
          name: e.name,
          username: e.username,
          phone: e.phone,
          profileImageUrl: e.image ?? '',
        ),
      )
          .toList(),
      userId: source?.user ?? 0,
      userHandle: source?.userInfo?.username.isNotEmpty == true
          ? '@${source!.userInfo!.username}'
          : '@unknown',
      isAnonymous: source?.isAnonymous ?? isAnonymous,
      isMyPoll: source?.isMyPoll ?? true,
      privacy: source?.privacy ?? privacyApiValue,
      allowComment: source?.allowComment ?? allowComments,
      topics: source?.topics
          .map(
            (e) => PollTopicItem(
          id: e.id,
          title: e.title,
          image: e.image ?? '',
        ),
      )
          .toList() ??
          selectedTopics
              .map(
                (e) => PollTopicItem(
              id: e.id,
              title: e.title,
              image: e.image ?? '',
            ),
          )
              .toList(),
    );
  }

  PollType _mapDynamicPollType(
      String pollTypeRaw,
      List<PollOption> mappedOptions,
      ) {
    if (pollTypeRaw == 'text_only') return PollType.text;
    if (pollTypeRaw == 'single_image') return PollType.imageText;
    if (pollTypeRaw == 'multiple_images') return PollType.image;

    final hasOptionImages = mappedOptions.any(
          (e) => (e.imageUrl ?? '').trim().isNotEmpty,
    );

    if (hasOptionImages) return PollType.image;
    if ((image ?? '').trim().isNotEmpty) return PollType.imageText;

    return PollType.text;
  }

  String _timeAgoFromCreatedAt(String? createdAt) {
    if (createdAt == null || createdAt.trim().isEmpty) return 'Just now';
    final parsed = DateTime.tryParse(createdAt);
    if (parsed == null) return 'Just now';

    final now = DateTime.now().toUtc();
    final diff = now.difference(parsed.toUtc());

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m Ago';
    if (diff.inHours < 24) return '${diff.inHours}h Ago';
    if (diff.inDays < 7) return '${diff.inDays}d Ago';
    return '${(diff.inDays / 7).floor()}w Ago';
  }



  @override
  void onClose() {
    _searchDebounce?.cancel();
    super.onClose();
  }
}