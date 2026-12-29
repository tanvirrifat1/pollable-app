import 'dart:convert';

import 'package:davebarzz/config/colors.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:davebarzz/config/utils.dart';
import 'package:davebarzz/presentation/common_widgets/common_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

import 'choose_topics_screen.dart';
import 'controller/create_poll_controller.dart';

class CreateSingleImagePollScreen extends StatefulWidget {
  const CreateSingleImagePollScreen({super.key});

  @override
  State<CreateSingleImagePollScreen> createState() =>
      _CreateSingleImagePollScreenState();
}

class _CreateSingleImagePollScreenState
    extends State<CreateSingleImagePollScreen> {
  late final CreatePollController controller;

  final TextEditingController _questionController = TextEditingController();
  final TextEditingController _expireDaysController =
  TextEditingController(text: '0');

  /// Server option id per text field when editing an existing poll, so
  /// renamed options keep their votes and removed ones are deleted.
  final Map<TextEditingController, int> _optionIds = {};

  final List<TextEditingController> _optionControllers = [
    TextEditingController(),
    TextEditingController(),
  ];

  final ScrollController _galleryScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    controller = Get.find<CreatePollController>();

    if (!controller.isEditMode) {
      controller.resetState();
    }

    _questionController.text = controller.title;
    _expireDaysController.text = controller.expireDays.toString();
    controller.onEditDurationLoaded = (days) {
      if (mounted) _expireDaysController.text = days.toString();
    };

    if (controller.options.length >= 2) {
      for (final c in _optionControllers) {
        c.dispose();
      }
      _optionControllers.clear();

      _optionIds.clear();
      for (final option in controller.options) {
        final optionController = TextEditingController(text: option.title);
        if (option.id != null) _optionIds[optionController] = option.id!;
        _optionControllers.add(optionController);
      }
    }

    _questionController.addListener(() {
      controller.setTitle(_questionController.text);
      if (mounted) setState(() {});
    });

    _expireDaysController.addListener(() {
      controller.setExpiry(
        expiresInDaysValue: controller.expiresInDays,
        expireDaysValue: int.tryParse(_expireDaysController.text.trim()) ?? 0,
      );
    });

    for (final optionController in _optionControllers) {
      optionController.addListener(_syncOptions);
    }

    _galleryScrollController.addListener(() {
      if (_galleryScrollController.position.pixels >=
          _galleryScrollController.position.maxScrollExtent - 300) {
        controller.loadMoreImagesFromSelectedAlbum();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (!controller.isEditMode) {
        controller.setPollType(CreatePollType.singleImage);
      }

      _syncOptions();
    });
  }

  void _syncOptions() {
    controller.setOptions(
      _optionControllers
          .map((e) => CreatePollOptionInput(id: _optionIds[e], title: e.text))
          .toList(),
    );
  }

  void _addOption() {
    setState(() {
      final optionController = TextEditingController();
      optionController.addListener(_syncOptions);
      _optionControllers.add(optionController);
    });
    _syncOptions();
  }

  void _removeOption(int index) {
    if (_optionControllers.length <= 2) return;
    setState(() {
      _optionControllers[index].dispose();
      _optionControllers.removeAt(index);
    });
    _syncOptions();
  }

  void _removeAll() {
    setState(() {
      for (final controller in _optionControllers) {
        controller.dispose();
      }
      _optionControllers
        ..clear()
        ..add(TextEditingController())
        ..add(TextEditingController());

      for (final optionController in _optionControllers) {
        optionController.addListener(_syncOptions);
      }
    });
    _syncOptions();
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
        controller.prepareGallerySheet();

        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.62,
            child: Obx(() {
              if (controller.isLoadingGallery.value) {
                return const Center(child: CircularProgressIndicator());
              }

              final albums = controller.galleryAlbums;
              final assets = controller.galleryAssets;

              if (albums.isEmpty && assets.isEmpty) {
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
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14.w),
                    child: Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 42.h,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: albums.length,
                              separatorBuilder: (_, __) => SizedBox(width: 8.w),
                              itemBuilder: (context, index) {
                                final album = albums[index];
                                final selected =
                                    controller.selectedAlbum.value?.id == album.id;

                                return GestureDetector(
                                  onTap: () async {
                                    await controller.loadImagesFromAlbum(album);
                                  },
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
                        SizedBox(width: 8.w),
                        GestureDetector(
                          onTap: () async {
                            Navigator.pop(context);
                            await controller.openCameraAndEdit();
                          },
                          child: Container(
                            width: 42.w,
                            height: 42.w,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: context.colorScheme.primaryContainer,
                              border: Border.all(
                                color: context.colorScheme.outline,
                              ),
                            ),
                            child: const Icon(Icons.camera_alt_outlined),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 12.h),
                  Expanded(
                    child: assets.isEmpty
                        ? const Center(child: Text('No images found'))
                        : GridView.builder(
                      controller: _galleryScrollController,
                      padding: EdgeInsets.all(12.r),
                      itemCount: assets.length +
                          (controller.isLoadingMoreGallery.value ? 1 : 0),
                      gridDelegate:
                      SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 8.w,
                        mainAxisSpacing: 8.h,
                      ),
                      itemBuilder: (context, index) {
                        if (index >= assets.length) {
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

                        final asset = assets[index];

                        return GestureDetector(
                          onTap: () async {
                            Navigator.pop(context);

                            await controller.selectGalleryAsset(asset);

                            if (mounted) {
                              setState(() {});
                            }
                          },
                          child: Obx(() {
                            final isSelected =
                                controller.selectedGalleryAsset.value?.id == asset.id;

                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(12.r),
                                  child: Image(
                                    image: AssetEntityImageProvider(
                                      asset,
                                      isOriginal: false,
                                      thumbnailSize: const ThumbnailSize.square(300),
                                    ),
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                if (isSelected)
                                  Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12.r),
                                      border: Border.all(
                                        color: context.colorScheme.primary,
                                        width: 3,
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          }),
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

  Widget _buildSelectedImagePreview() {
    return Obx(() {
      final file = controller.selectedImageFile.value;
      final imageUrl = controller.selectedImageDataUrl.value ?? controller.image;

      final hasNetworkImage = imageUrl != null &&
          imageUrl.trim().isNotEmpty &&
          !imageUrl.startsWith('data:image');

      final hasDataImage = imageUrl != null &&
          imageUrl.trim().isNotEmpty &&
          imageUrl.startsWith('data:image');

      if (file == null && !hasNetworkImage && !hasDataImage) {
        return const SizedBox.shrink();
      }

      Widget imageWidget;

      if (file != null) {
        imageWidget = Image.file(file, fit: BoxFit.cover);
      } else if (hasNetworkImage) {
        imageWidget = Image.network(
          imageUrl,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _UploadPhotoCard(
            onTap: _openGalleryBottomSheet,
          ),
        );
      } else {
        imageWidget = Image.memory(
          base64Decode(imageUrl!.split(',').last),
          fit: BoxFit.cover,
        );
      }

      return Container(
        width: double.infinity,
        height: 165.h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: context.colorScheme.outline),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(14.r),
              child: imageWidget,
            ),
            Positioned(
              top: 10.h,
              right: 10.w,
              child: Row(
                children: [
                  GestureDetector(
                    onTap: _openGalleryBottomSheet,
                    child: Container(
                      padding: EdgeInsets.all(8.r),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.45),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.edit_outlined, color: Colors.white),
                    ),
                  ),
                  SizedBox(width: 8.w),
                  GestureDetector(
                    onTap: controller.clearSelectedImage,
                    child: Container(
                      padding: EdgeInsets.all(8.r),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.45),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  void _showValidationError(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  bool _validateBeforeNext() {
    if (_questionController.text.trim().isEmpty) {
      _showValidationError('Please enter a poll title.');
      return false;
    }

    final imageUrl = controller.selectedImageDataUrl.value ?? controller.image;
    final hasImage = controller.selectedImageFile.value != null ||
        (imageUrl != null && imageUrl.trim().isNotEmpty);

    if (!hasImage) {
      _showValidationError('Please upload a poll image.');
      return false;
    }

    final filledOptions = _optionControllers
        .where((e) => e.text.trim().isNotEmpty)
        .toList();

    if (filledOptions.length < 2) {
      _showValidationError('Please add at least 2 options.');
      return false;
    }

    return true;
  }

  @override
  void dispose() {
    _questionController.dispose();
    controller.onEditDurationLoaded = null;
    _expireDaysController.dispose();
    for (final controller in _optionControllers) {
      controller.dispose();
    }
    _galleryScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return GetBuilder<CreatePollController>(
      builder: (pollController) {
        final expiresInDays = pollController.expiresInDays;

        return Scaffold(
          backgroundColor: isDark ? appDarkBackground : appLightBackground,
          appBar: AppBar(
            backgroundColor: isDark ? appDarkBackground : appLightBackground,
            elevation: 0,
            scrolledUnderElevation: 0,
            leading: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: Icon(
                Icons.arrow_back_ios_new,
                size: 20.sp,
                color: isDark ? appDarkTextPrimary : appLightTextPrimary,
              ),
            ),
            centerTitle: true,
            title: Text(
              'Create Poll',
              style: ContextExtension(context).textTheme.headlineMedium,
            ),
            actions: [
              TextButton(
                onPressed: () {
                  _syncOptions();

                  if (!_validateBeforeNext()) return;

                  controller.setTitle(_questionController.text.trim());
                  context.screenPush(const ChooseTopicsScreen());
                },
                child: shaderMask(
                  child: const Text('Next'),
                ),
              ),
              horizontalSpace(6),
            ],
          ),
          body: Column(
            children: [
              Divider(color: context.colorScheme.outline),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 24.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Obx(() {
                        final file = controller.selectedImageFile.value;
                        final imageUrl =
                            controller.selectedImageDataUrl.value ?? controller.image;

                        final hasImage = file != null ||
                            (imageUrl != null && imageUrl.trim().isNotEmpty);

                        return hasImage
                            ? _buildSelectedImagePreview()
                            : _UploadPhotoCard(
                          onTap: _openGalleryBottomSheet,
                        );
                      }),
                      verticalSpace(24),
                      _PollUnderlineField(
                        hint: 'poll title or question',
                        trailingText: '${_questionController.text.length}/150',
                        controller: _questionController,
                      ),
                      verticalSpace(26),
                      ...List.generate(
                        _optionControllers.length,
                            (index) => Padding(
                          padding: EdgeInsets.only(bottom: 18.h),
                          child: _RemovableOptionRow(
                            hint: 'Option ${index + 1}',
                            controller: _optionControllers[index],
                            onRemove: () => _removeOption(index),
                          ),
                        ),
                      ),
                      _AddRemoveOptionRow(
                        onAddOption: _addOption,
                        onRemoveAll: _removeAll,
                      ),
                      verticalSpace(30),
                      _PollDurationRow(
                        value: expiresInDays,
                        expireDaysController: _expireDaysController,
                        onChanged: (value) {
                          pollController.setExpiry(
                            expiresInDaysValue: value,
                            expireDaysValue:
                            int.tryParse(_expireDaysController.text) ?? 0,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _UploadPhotoCard extends StatelessWidget {
  final VoidCallback onTap;

  const _UploadPhotoCard({
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 165.h,
        decoration: BoxDecoration(
          color: isDark ? appDarkCardBG : const Color(0xFFF2F7FF),
          borderRadius: BorderRadius.circular(14.r),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [gradientBlue, gradientPurple],
              ).createShader(bounds),
              child: Icon(
                Icons.add_photo_alternate_outlined,
                size: 52.sp,
                color: Colors.white,
              ),
            ),
            verticalSpace(10),
            ShaderMask(
              shaderCallback: (bounds) => const LinearGradient(
                colors: [gradientBlue, gradientPurple],
              ).createShader(bounds),
              child: Text(
                'Upload Photo',
                style: TextStyle(
                  fontSize: 22.sp,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PollUnderlineField extends StatelessWidget {
  final String hint;
  final String trailingText;
  final TextEditingController controller;

  const _PollUnderlineField({
    required this.hint,
    required this.trailingText,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return Column(
      children: [
        Theme(
          data: Theme.of(context).copyWith(
            inputDecorationTheme: const InputDecorationTheme(
              border: InputBorder.none,
            ),
          ),
          child: TextField(
            controller: controller,
            style: TextStyle(
              fontSize: 16.sp,
              fontWeight: FontWeight.w400,
              color: isDark ? appDarkTextPrimary : appLightTextPrimary,
            ),
            decoration: InputDecoration(
              isDense: true,
              contentPadding: EdgeInsets.zero,
              hintText: hint,
              hintStyle: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w400,
                color:
                isDark ? appDarkTextSecondary : appLightTextSecondary,
              ),
              border: InputBorder.none,
            ),
          ),
        ),
        verticalSpace(10),
        Divider(
          height: 1,
          thickness: 1,
          color: context.colorScheme.outline,
        ),
        verticalSpace(4),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              trailingText,
              style: ContextExtension(context).textTheme.bodyMedium?.copyWith(fontSize: 14),
            ),
          ],
        ),
      ],
    );
  }
}

class _RemovableOptionRow extends StatelessWidget {
  final String hint;
  final TextEditingController controller;
  final VoidCallback onRemove;

  const _RemovableOptionRow({
    required this.hint,
    required this.controller,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Theme(
                data: Theme.of(context).copyWith(
                  inputDecorationTheme: const InputDecorationTheme(
                    border: InputBorder.none,
                  ),
                ),
                child: TextField(
                  controller: controller,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w400,
                    color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                    hintText: hint,
                    hintStyle: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w400,
                      color: isDark
                          ? appDarkTextSecondary
                          : appLightTextSecondary,
                    ),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            GestureDetector(
              onTap: onRemove,
              child: Icon(
                Icons.close,
                size: 24.sp,
                color: isDark ? appDarkTextSecondary : appLightTextSecondary,
              ),
            ),
          ],
        ),
        verticalSpace(10),
        Divider(
          height: 1,
          thickness: 1,
          color: isDark ? appDarkBorder : appLightBorder,
        ),
      ],
    );
  }
}

class _AddRemoveOptionRow extends StatelessWidget {
  final VoidCallback onAddOption;
  final VoidCallback onRemoveAll;

  const _AddRemoveOptionRow({
    required this.onAddOption,
    required this.onRemoveAll,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return Row(
      children: [
        GestureDetector(
          onTap: onAddOption,
          child: Row(
            children: [
              Icon(
                Icons.add,
                size: 24.sp,
                color: isDark ? appDarkTextPrimary : appLightTextPrimary,
              ),
              horizontalSpace(10),
              Text(
                'Add option',
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w400,
                  color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        GestureDetector(
          onTap: onRemoveAll,
          child: Row(
            children: [
              Text(
                'Remove all',
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w400,
                  color:
                  isDark ? appDarkTextSecondary : appLightTextSecondary,
                ),
              ),
              horizontalSpace(8),
              Icon(
                Icons.close,
                size: 22.sp,
                color: isDark ? appDarkTextSecondary : appLightTextSecondary,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PollDurationRow extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final TextEditingController expireDaysController;

  const _PollDurationRow({
    required this.value,
    required this.onChanged,
    required this.expireDaysController,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Divider(
          height: 1,
          thickness: 1,
          color: isDark ? appDarkBorder : appLightBorder,
        ),
        verticalSpace(14),
        Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 24.sp,
              color: isDark ? appDarkTextPrimary : appLightTextPrimary,
            ),
            horizontalSpace(10),
            Expanded(
              child: Text(
                'Poll Duration',
                style: TextStyle(
                  fontSize: 17.sp,
                  fontWeight: FontWeight.w500,
                  color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                ),
              ),
            ),
            Switch(
              thumbIcon: WidgetStateProperty.all(
                const Icon(Icons.circle, color: Colors.white),
              ),
              activeTrackColor: gradientBlue,
              inactiveTrackColor: const Color(0XFF475569),
              trackOutlineColor:
              WidgetStateProperty.all(Colors.transparent),
              value: value,
              onChanged: onChanged,
            ),
          ],
        ),
        verticalSpace(4),
        Padding(
          padding: EdgeInsets.only(left: 34.w),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              value ? 'Expires in (days)' : 'Poll will never expire',
              style: TextStyle(
                fontSize: 15.sp,
                fontWeight: FontWeight.w400,
                color:
                isDark ? appDarkTextSecondary : appLightTextSecondary,
              ),
            ),
          ),
        ),
        if (value) ...[
          verticalSpace(10),
          Padding(
            padding: EdgeInsets.only(left: 34.w),
            child: SizedBox(
              width: 120.w,
              height: 38.h,
              child: TextField(
                controller: expireDaysController,
                keyboardType: TextInputType.number,
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w400,
                  color: isDark ? appDarkTextPrimary : appLightTextPrimary,
                ),
                decoration: InputDecoration(
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 14.w,
                    vertical: 8.h,
                  ),
                  hintText: '0',
                  hintStyle: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w400,
                    color: isDark
                        ? appDarkTextSecondary
                        : appLightTextSecondary,
                  ),
                  filled: false,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.r),
                    borderSide: BorderSide(
                      color: isDark ? appDarkBorder : appLightBorder,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.r),
                    borderSide: BorderSide(
                      color: isDark ? appDarkBorder : appLightBorder,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8.r),
                    borderSide: BorderSide(
                      color: isDark ? appDarkBorder : appLightBorder,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}