import 'package:davebarzz/services/app_snackbar.dart';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:davebarzz/config/user_choices.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:mime/mime.dart';
import 'package:photo_manager/photo_manager.dart';

import '../../../data/models/profile/profile_response_model.dart';
import '../../../domain/usecases/delete_profile_usecase.dart';
import '../../../domain/usecases/get_notification_settings_usecase.dart';
import '../../../domain/usecases/get_profile_usecase.dart';
import '../../../domain/usecases/update_account_privacy_usecase.dart';
import '../../../domain/usecases/update_notification_settings_usecase.dart';
import '../../../domain/usecases/update_profile_usecase.dart';

class ProfileController extends GetxController {
  final GetProfileUseCase getProfileUseCase;
  final UpdateProfileUseCase updateProfileUseCase;
  final DeleteProfileUseCase deleteProfileUseCase;
  final UpdateAccountPrivacyUseCase updateAccountPrivacyUseCase;
  final GetNotificationSettingsUseCase getNotificationSettingsUseCase;
  final UpdateNotificationSettingsUseCase updateNotificationSettingsUseCase;

  ProfileController({
    required this.getProfileUseCase,
    required this.updateProfileUseCase,
    required this.deleteProfileUseCase,
    required this.updateAccountPrivacyUseCase,
    required this.getNotificationSettingsUseCase,
    required this.updateNotificationSettingsUseCase,
  });

  final isLoading = false.obs;
  final isUpdating = false.obs;
  final isDeleting = false.obs;

  final profile = Rxn<ProfileDataModel>();

  final bioController = TextEditingController();
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();

  final RxBool isPrivacyUpdating = false.obs;
  final RxBool accountPrivate = false.obs;

  final RxBool isNotificationLoading = false.obs;
  final RxBool isNotificationUpdating = false.obs;
  final RxBool notificationOn = false.obs;

  DateTime? birthDate;
  String? gender;
  String? ethnicity;
  final Rxn<File> selectedImageFile = Rxn<File>();
  final RxnString selectedImageDataUrl = RxnString();

  final RxList<AssetPathEntity> galleryAlbums = <AssetPathEntity>[].obs;
  final Rxn<AssetPathEntity> selectedAlbum = Rxn<AssetPathEntity>();
  final RxList<AssetEntity> galleryAssets = <AssetEntity>[].obs;
  final Rxn<AssetEntity> selectedGalleryAsset = Rxn<AssetEntity>();

  final RxBool isLoadingGallery = false.obs;
  final RxBool isLoadingMoreGallery = false.obs;
  final RxBool hasMoreGalleryImages = true.obs;

  static const int galleryPageSize = 60;

  final Map<String, List<AssetEntity>> _albumAssetsCache = {};
  final Map<String, int> _albumTotalCache = {};

  @override
  void onInit() {
    super.onInit();
    fetchProfile();
    fetchNotificationSettings();
  }

  Future<void> fetchProfile() async {
    try {
      isLoading.value = true;

      final result = await getProfileUseCase.call();
      profile.value = result;

      accountPrivate.value = result.isPrivate;

      bioController.text = result.biodata;
      nameController.text = result.name;
      emailController.text = result.email;
      phoneController.text = result.phone;

      gender = _validChoice(result.gender, UserChoices.genders);
      ethnicity = _validChoice(result.ethnicity, UserChoices.ethnicities);

      if (result.dateOfBirth.isNotEmpty) {
        birthDate = DateTime.tryParse(result.dateOfBirth);
      }
    } catch (e) {
      AppSnackbar.show(
        'Error',
        'Failed to fetch profile',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isLoading.value = false;
      update();
    }
  }

  Future<void> updateProfile() async {
    try {
      isUpdating.value = true;

      final formattedDate = birthDate != null
          ? '${birthDate!.year.toString().padLeft(4, '0')}-${birthDate!.month.toString().padLeft(2, '0')}-${birthDate!.day.toString().padLeft(2, '0')}'
          : '';

      final result = await updateProfileUseCase.call(
        UpdateProfileParams(
          email: emailController.text.trim(),
          dateOfBirth: formattedDate,
          gender: gender ?? '',
          ethnicity: ethnicity ?? '',
          biodata: bioController.text.trim(),
          image: selectedImageFile.value,
        ),
      );

      profile.value = result;

      bioController.text = result.biodata;
      nameController.text = result.name;
      emailController.text = result.email;
      phoneController.text = result.phone;

      gender = _validChoice(result.gender, UserChoices.genders);
      ethnicity = _validChoice(result.ethnicity, UserChoices.ethnicities);
      birthDate = result.dateOfBirth.isNotEmpty
          ? DateTime.tryParse(result.dateOfBirth)
          : null;

      AppSnackbar.show(
        'Success',
        'Profile updated successfully',
        snackPosition: SnackPosition.BOTTOM,
      );

      update();
    } catch (e) {
      AppSnackbar.show(
        'Error',
        e is String && e.isNotEmpty ? e : 'Failed to update profile',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isUpdating.value = false;
      update();
    }
  }

  Future<void> selectProfileImageFile(File file) async {
    selectedImageFile.value = file;
  }

  void clearSelectedProfileImage() {
    selectedImageFile.value = null;
  }

  Future<bool> requestGalleryPermission() async {
    final permission = await PhotoManager.requestPermissionExtend();
    return permission.hasAccess;
  }

  Future<void> prepareGallerySheet() async {
    isLoadingGallery.value = true;
    isLoadingMoreGallery.value = false;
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
      );

      if (recentAlbums.isNotEmpty) {
        selectedAlbum.value = recentAlbums.first;
        galleryAlbums.assignAll(recentAlbums);
        await loadInitialImagesFromAlbum(recentAlbums.first);
      }

      Future.microtask(() async {
        final allAlbums = await PhotoManager.getAssetPathList(
          type: RequestType.image,
          hasAll: true,
          onlyAll: false,
        );

        if (allAlbums.isNotEmpty) {
          galleryAlbums.assignAll(
            _mergeAlbumsKeepingRecentFirst(
              recentAlbums: recentAlbums,
              allAlbums: allAlbums,
            ),
          );
        }
      });
    } finally {
      isLoadingGallery.value = false;
    }
  }

  Future<void> loadInitialImagesFromAlbum(AssetPathEntity album) async {
    selectedAlbum.value = album;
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

    final assets = await album.getAssetListRange(start: start, end: end);
    final latestFirst = assets.reversed.toList();

    galleryAssets.assignAll(latestFirst);
    _albumAssetsCache[album.id] = List<AssetEntity>.from(latestFirst);
    hasMoreGalleryImages.value = start > 0;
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

      final assets = await album.getAssetListRange(start: start, end: end);
      final latestFirstChunk = assets.reversed.toList();

      final updated = [...galleryAssets, ...latestFirstChunk];
      galleryAssets.assignAll(updated);
      _albumAssetsCache[album.id] = List<AssetEntity>.from(updated);

      hasMoreGalleryImages.value = start > 0;
    } finally {
      isLoadingMoreGallery.value = false;
    }
  }

  List<AssetPathEntity> _mergeAlbumsKeepingRecentFirst({
    required List<AssetPathEntity> recentAlbums,
    required List<AssetPathEntity> allAlbums,
  }) {
    final result = <AssetPathEntity>[];
    final seen = <String>{};

    for (final album in [...recentAlbums, ...allAlbums]) {
      if (seen.add(album.id)) result.add(album);
    }

    return result;
  }

  Future<void> selectGalleryAsset(AssetEntity asset) async {
    final file = await asset.file;
    if (file == null) return;

    final croppedFile = await ImageCropper().cropImage(
      sourcePath: file.path,
      aspectRatio: const CropAspectRatio(
        ratioX: 1,
        ratioY: 1,
      ),
      compressQuality: 90,
      uiSettings: [
        AndroidUiSettings(
          toolbarTitle: 'Crop Profile Photo',
          toolbarColor: Colors.black,
          toolbarWidgetColor: Colors.white,
          lockAspectRatio: true,
          hideBottomControls: false,
        ),
        IOSUiSettings(
          title: 'Crop Profile Photo',
          aspectRatioLockEnabled: true,
          resetAspectRatioEnabled: false,
        ),
      ],
    );

    if (croppedFile == null) return;

    selectedGalleryAsset.value = asset;
    selectedImageFile.value = File(croppedFile.path);
  }

  Future<void> selectImageFile(File file) async {
    final bytes = await file.readAsBytes();
    final mimeType = lookupMimeType(file.path) ?? 'image/jpeg';
    final base64Data = base64Encode(bytes);

    selectedImageFile.value = file;
    selectedImageDataUrl.value = 'data:$mimeType;base64,$base64Data';

    update();
  }

  void clearSelectedImage() {
    selectedImageFile.value = null;
    selectedImageDataUrl.value = null;
    update();
  }

  Future<bool> updateAccountPrivacy({
    required bool isPrivate,
    bool showSnackbar = true,
  }) async {
    if (isPrivacyUpdating.value) return false;

    final previousValue = accountPrivate.value;

    try {
      isPrivacyUpdating.value = true;

      // Instant UI update
      accountPrivate.value = isPrivate;

      final result = await updateAccountPrivacyUseCase.call(
        isPrivate: isPrivate,
      );

      accountPrivate.value = result;

      if (showSnackbar) {
        AppSnackbar.show(
          'Success',
          result ? 'Account is now Private' : 'Account is now Public',
          snackPosition: SnackPosition.BOTTOM,
        );
      }

      return true;
    } catch (e) {
      // Rollback if API fails
      accountPrivate.value = previousValue;

      AppSnackbar.show(
        'Error',
        e.toString().replaceFirst('Exception: ', ''),
        snackPosition: SnackPosition.BOTTOM,
      );

      return false;
    } finally {
      isPrivacyUpdating.value = false;
    }
  }

  Future<bool> deleteProfile({required String password, String? reason}) async {
    try {
      isDeleting.value = true;

      await deleteProfileUseCase(password: password, reason: reason);

      AppSnackbar.show(
        'Success',
        'Account deleted successfully',
        snackPosition: SnackPosition.BOTTOM,
      );

      return true;
    } catch (e) {
      AppSnackbar.show(
        'Error',
        e.toString(),
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    } finally {
      isDeleting.value = false;
      update();
    }
  }

  String get fullImageUrl {
    final imagePath = profile.value?.image ?? '';
    if (imagePath.isEmpty) return '';
    if (imagePath.startsWith('http')) return imagePath;

    // Replace with your existing baseUrl constant if needed
    return imagePath;
  }

  String get username => profile.value?.username ?? '';
  String get name => profile.value?.name ?? '';
  String get bio => profile.value?.biodata ?? '';
  String get email => profile.value?.email ?? '';
  String get phone => profile.value?.phone ?? '';
  bool get isPremium => profile.value?.isPremium ?? false;

  /// The backend choice key if it is one the UI offers, else null
  /// (a value missing from a dropdown's items would crash it).
  String? _validChoice(String value, Map<String, String> choices) {
    final key = value.trim().toLowerCase();
    return choices.containsKey(key) ? key : null;
  }

  Future<void> fetchNotificationSettings() async {
    try {
      isNotificationLoading.value = true;
      final result = await getNotificationSettingsUseCase.call();
      notificationOn.value = result;
    } catch (e) {
      AppSnackbar.show(
        'Error',
        'Failed to fetch notification settings',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      isNotificationLoading.value = false;
    }
  }

  Future<bool> updateNotificationSettings({
    required bool value,
  }) async {
    final previousValue = notificationOn.value;

    try {
      isNotificationUpdating.value = true;
      notificationOn.value = value;

      final result = await updateNotificationSettingsUseCase.call(
        notificationOn: value,
      );

      notificationOn.value = result;

      AppSnackbar.show(
        'Success',
        result
            ? 'Notifications enabled successfully'
            : 'Notifications disabled successfully',
        snackPosition: SnackPosition.BOTTOM,
      );

      return true;
    } catch (e) {
      notificationOn.value = previousValue;

      AppSnackbar.show(
        'Error',
        e.toString().replaceFirst('Exception: ', ''),
        snackPosition: SnackPosition.BOTTOM,
      );

      return false;
    } finally {
      isNotificationUpdating.value = false;
    }
  }

  @override
  void onClose() {
    bioController.dispose();
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    super.onClose();
  }
}