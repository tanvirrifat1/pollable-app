import 'dart:io';

import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/gen/assets.gen.dart';
import 'package:davebarzz/presentation/onboarding/controller/onboarding_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

import 'notification_permission_screen.dart';

class BioScreen extends StatefulWidget {
  const BioScreen({super.key});

  @override
  State<BioScreen> createState() => _BioScreenState();
}

class _BioScreenState extends State<BioScreen> {
  late final OnboardingController controller;
  final TextEditingController bioController = TextEditingController();
  final ScrollController _galleryScrollController = ScrollController();

  final RxList<AssetPathEntity> galleryAlbums = <AssetPathEntity>[].obs;
  final Rxn<AssetPathEntity> selectedAlbum = Rxn<AssetPathEntity>();
  final RxList<AssetEntity> galleryAssets = <AssetEntity>[].obs;
  final RxBool isLoadingGallery = false.obs;
  final RxBool isLoadingMoreGallery = false.obs;
  final RxBool hasMoreGalleryImages = true.obs;

  static const int galleryPageSize = 60;
  final Map<String, List<AssetEntity>> _albumAssetsCache = {};
  final Map<String, int> _albumTotalCache = {};

  @override
  void initState() {
    super.initState();

    controller = Get.find<OnboardingController>();
    bioController.text = controller.biodata.value;

    _galleryScrollController.addListener(() {
      if (_galleryScrollController.position.pixels >=
          _galleryScrollController.position.maxScrollExtent - 300) {
        _loadMoreImagesFromSelectedAlbum();
      }
    });
  }

  @override
  void dispose() {
    bioController.dispose();
    _galleryScrollController.dispose();
    super.dispose();
  }

  Future<bool> _requestGalleryPermission() async {
    final permission = await PhotoManager.requestPermissionExtend();
    return permission.hasAccess;
  }

  Future<void> _prepareGallerySheet() async {
    isLoadingGallery.value = true;
    isLoadingMoreGallery.value = false;
    hasMoreGalleryImages.value = true;
    galleryAssets.clear();

    try {
      final hasAccess = await _requestGalleryPermission();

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
        await _loadInitialImagesFromAlbum(recentAlbums.first);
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
    } catch (_) {
      galleryAssets.clear();
    } finally {
      isLoadingGallery.value = false;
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

  Future<void> _loadInitialImagesFromAlbum(AssetPathEntity album) async {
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

    final assets = await album.getAssetListRange(
      start: start,
      end: end,
    );

    final latestFirst = assets.reversed.toList();

    galleryAssets.assignAll(latestFirst);
    _albumAssetsCache[album.id] = List<AssetEntity>.from(latestFirst);
    hasMoreGalleryImages.value = start > 0;
  }

  Future<void> _loadImagesFromAlbum(AssetPathEntity album) async {
    isLoadingGallery.value = true;
    try {
      await _loadInitialImagesFromAlbum(album);
    } finally {
      isLoadingGallery.value = false;
    }
  }

  Future<void> _loadMoreImagesFromSelectedAlbum() async {
    final album = selectedAlbum.value;
    if (album == null) return;
    if (isLoadingMoreGallery.value || !hasMoreGalleryImages.value) return;

    isLoadingMoreGallery.value = true;

    try {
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
    } finally {
      isLoadingMoreGallery.value = false;
    }
  }

  Future<void> _selectGalleryAsset(AssetEntity asset) async {
    final file = await asset.file;
    if (file == null) return;

    controller.setImage(file);

    if (mounted) {
      Navigator.pop(context);
    }
  }

  void _openGalleryBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) {
        _prepareGallerySheet();

        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.62,
            child: Obx(() {
              if (isLoadingGallery.value) {
                return const Center(child: CircularProgressIndicator());
              }

              if (galleryAlbums.isEmpty && galleryAssets.isEmpty) {
                return Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    child: Text(
                      'Could not load gallery. Please allow photo access from settings.',
                      textAlign: TextAlign.center,
                      style: context.bodyMedium,
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  SizedBox(height: 12.h),

                  Container(
                    width: 42.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: context.colorScheme.outline,
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                  ),

                  SizedBox(height: 12.h),

                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14.w),
                    child: SizedBox(
                      height: 42.h,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: galleryAlbums.length,
                        separatorBuilder: (_, __) => SizedBox(width: 8.w),
                        itemBuilder: (context, index) {
                          final album = galleryAlbums[index];
                          final selected = selectedAlbum.value?.id == album.id;

                          return GestureDetector(
                            onTap: () => _loadImagesFromAlbum(album),
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: 12.w,
                                vertical: 10.h,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? context.colorScheme.primaryContainer
                                    : context.colorScheme.surface,
                                borderRadius: BorderRadius.circular(20.r),
                                border: Border.all(
                                  color: selected
                                      ? context.colorScheme.primary
                                      : context.colorScheme.outline,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  album.name,
                                  style: context.bodySmall,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  SizedBox(height: 12.h),

                  Expanded(
                    child: galleryAssets.isEmpty
                        ? const Center(child: Text('No images found'))
                        : GridView.builder(
                      controller: _galleryScrollController,
                      padding: EdgeInsets.all(12.r),
                      itemCount: galleryAssets.length +
                          (isLoadingMoreGallery.value ? 1 : 0),
                      gridDelegate:
                      SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 8.w,
                        mainAxisSpacing: 8.h,
                      ),
                      itemBuilder: (context, index) {
                        if (index >= galleryAssets.length) {
                          return const Center(
                            child: SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            ),
                          );
                        }

                        final asset = galleryAssets[index];

                        return GestureDetector(
                          onTap: () => _selectGalleryAsset(asset),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12.r),
                            child: Image(
                              image: AssetEntityImageProvider(
                                asset,
                                isOriginal: false,
                                thumbnailSize:
                                const ThumbnailSize.square(300),
                              ),
                              fit: BoxFit.cover,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            }),
          ),
        );
      },
    );
  }

  void _goNext() {
    controller.setBio(bioController.text.trim());
    context.screenPush(const NotificationPermissionScreen());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _goNext,
                    child: ShaderMask(
                      blendMode: BlendMode.srcIn,
                      shaderCallback: (Rect bounds) {
                        return const LinearGradient(
                          colors: [gradientBlue, gradientPurple],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ).createShader(bounds);
                      },
                      child: Text(
                        'Skip',
                        style: ContextExtension(context).textTheme.bodyMedium,
                      ),
                    ),
                  )
                ],
              ),

              verticalSpace(context.deviceScreenHeight * 0.06),

              Center(
                child: GestureDetector(
                  onTap: _openGalleryBottomSheet,
                  child: Obx(() {
                    final image = controller.selectedImage.value;

                    return Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          width: 120.w,
                          height: 120.w,
                          decoration: BoxDecoration(
                            color: appBlue200,
                            shape: BoxShape.circle,
                            image: image != null
                                ? DecorationImage(
                              image: FileImage(image),
                              fit: BoxFit.cover,
                            )
                                : null,
                          ),
                          child: image == null
                              ? Center(
                            child: Image.asset(
                              Assets.images.camera.path,
                              width: 42.w,
                              height: 42.w,
                            ),
                          )
                              : null,
                        ),
                        Container(
                          width: 34.w,
                          height: 34.w,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [gradientBlue, gradientPurple],
                            ),
                            border: Border.all(
                              color: context.colorScheme.surface,
                              width: 2,
                            ),
                          ),
                          child: Icon(
                            Icons.camera_alt_outlined,
                            color: Colors.white,
                            size: 18.r,
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),

              const SizedBox(height: 20),

              Text(
                "Bio",
                style: ContextExtension(context).textTheme.labelLarge,
              ),

              verticalSpace(15),

              TextField(
                controller: bioController,
                maxLines: 4,
                cursorColor: context.colorScheme.onSurface,
                onChanged: controller.setBio,
                decoration: InputDecoration(
                  hintText: "Write a short bio about yourself",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  contentPadding: const EdgeInsets.all(16),
                ),
              ),

              const Spacer(),

              Container(
                margin: EdgeInsets.only(bottom: 20.h),
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: const LinearGradient(
                    colors: [gradientBlue, gradientPurple],
                  ),
                ),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: _goNext,
                  child: const Text(
                    "Continue",
                    style: TextStyle(fontSize: 18, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
