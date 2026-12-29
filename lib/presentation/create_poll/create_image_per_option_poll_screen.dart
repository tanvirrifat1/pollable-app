import 'dart:convert';
import 'dart:typed_data';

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

class CreateImagePerOptionPollScreen extends StatefulWidget {
  const CreateImagePerOptionPollScreen({super.key});

  @override
  State<CreateImagePerOptionPollScreen> createState() =>
      _CreateImagePerOptionPollScreenState();
}

class _CreateImagePerOptionPollScreenState
    extends State<CreateImagePerOptionPollScreen> {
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
  int? _pendingOptionIndex;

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
        controller.setPollType(CreatePollType.imagePerOption);
      }

      _syncOptions();
    });
  }

  void _syncOptions() {
    final oldOptions = controller.options;

    controller.setOptions(
      List.generate(
        _optionControllers.length,
            (index) => CreatePollOptionInput(
          id: _optionIds[_optionControllers[index]],
          title: _optionControllers[index].text,
          image: index < oldOptions.length ? oldOptions[index].image : null,
        ),
      ),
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

    final oldOptions = List<CreatePollOptionInput>.from(controller.options);

    setState(() {
      _optionControllers[index].dispose();
      _optionControllers.removeAt(index);
    });

    controller.setOptions(
      List.generate(
        _optionControllers.length,
            (i) {
          final sourceIndex = i >= index ? i + 1 : i;
          return CreatePollOptionInput(
            id: _optionIds[_optionControllers[i]],
            title: _optionControllers[i].text,
            image: sourceIndex < oldOptions.length ? oldOptions[sourceIndex].image : null,
          );
        },
      ),
    );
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

    controller.setOptions([
      CreatePollOptionInput(),
      CreatePollOptionInput(),
    ]);
  }

  void _addPhoto() {
    // keep placeholder, no navigation/UI change
  }

  void _openGalleryBottomSheetForOption(int index) {
    _pendingOptionIndex = index;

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
                              itemBuilder: (context, albumIndex) {
                                final album = albums[albumIndex];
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
                            if (_pendingOptionIndex != null) {
                              await controller.openCameraAndEditForOption(
                                _pendingOptionIndex!,
                              );
                            }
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
                            if (_pendingOptionIndex != null) {
                              await controller.selectGalleryAssetForOption(
                                asset: asset,
                                index: _pendingOptionIndex!,
                              );
                            }
                            if (mounted) {
                              Navigator.pop(context);
                            }
                          },
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12.r),
                            child: _SafeAssetThumbnail(asset: asset)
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

    final filledOptionIndexes = <int>[];

    for (int i = 0; i < _optionControllers.length; i++) {
      if (_optionControllers[i].text.trim().isNotEmpty) {
        filledOptionIndexes.add(i);
      }
    }

    if (filledOptionIndexes.length < 2) {
      _showValidationError('Please add at least 2 options.');
      return false;
    }

    for (final index in filledOptionIndexes) {
      final image = index < controller.options.length
          ? controller.options[index].image
          : null;

      if (image == null || image.trim().isEmpty) {
        _showValidationError('Please upload image for Option ${index + 1}.');
        return false;
      }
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
              style: TextStyle(
                fontSize: 22.sp,
                fontWeight: FontWeight.w600,
                color: isDark ? appDarkTextPrimary : appLightTextPrimary,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  _syncOptions();

                  if (!_validateBeforeNext()) return;

                  controller.setTitle(_questionController.text.trim());
                  context.screenPush(const ChooseTopicsScreen());
                },
                child: Text(
                  'Next',
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF5B6CFF),
                  ),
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
                  padding: EdgeInsets.only(top: 18.h, bottom: 24.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        height: 124.h,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          padding: EdgeInsets.symmetric(horizontal: 20.w),
                          itemCount: pollController.options.length + 1,
                          itemBuilder: (context, index) {
                            if (index == pollController.options.length) {
                              return _AddPhotoCard(
                                onTap: _addOption,
                              );
                            }

                            final option = pollController.options[index];

                            return _DynamicImageOptionCard(
                              index: index,
                              title: option.title.trim().isEmpty ? 'Option ${index + 1}' : option.title,
                              imageDataUrl: option.image,
                              onTap: () => _openGalleryBottomSheetForOption(index),
                              onRemove: () => controller.clearOptionImage(index),
                            );
                          },
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.fromLTRB(20.w, 22.h, 20.w, 0),
                        child: Column(
                          children: [
                            _PollUnderlineField(
                              hint: 'poll title or question',
                              trailingText:
                              '${_questionController.text.length}/150',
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
                                  int.tryParse(_expireDaysController.text) ??
                                      0,
                                );
                              },
                            ),
                          ],
                        ),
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

class _ImageOptionCard extends StatelessWidget {
  final int index;
  final String title;
  final String imagePath;

  const _ImageOptionCard({
    required this.index,
    required this.title,
    required this.imagePath,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150.w,
      height: 124.h,
      margin: EdgeInsets.only(right: 8.w),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8.r),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            imagePath,
            fit: BoxFit.cover,
          ),
          Positioned(
            top: 8.h,
            left: 8.w,
            child: Container(
              width: 30.w,
              height: 30.w,
              decoration: BoxDecoration(
                color: context.colorScheme.secondaryContainer,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                '$index',
                style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            bottom: 0,
            width: 150.w,
            height: 30.h,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.7),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 10.w,
            bottom: 10.h,
            child: Text(
              title,
              style: TextStyle(
                fontSize: 16.sp,
                fontWeight: FontWeight.w400,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddPhotoCard extends StatelessWidget {
  final VoidCallback onTap;

  const _AddPhotoCard({
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = ContextExtension(context).isDarkMode;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 150.w,
        height: 124.h,
        margin: EdgeInsets.only(right: 8.w),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF324766) : const Color(0xFFDDE7F5),
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            shaderMask(
              child: Icon(
                Icons.add,
                size: 32.sp,
              ),
            ),
            verticalSpace(10),
            shaderMask(
              child: Text(
                'Add Photo',
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.w500,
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

class _DynamicImageOptionCard extends StatelessWidget {
  final int index;
  final String title;
  final String? imageDataUrl;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _DynamicImageOptionCard({
    required this.index,
    required this.title,
    required this.imageDataUrl,
    required this.onTap,
    required this.onRemove,
  });

  Widget _buildImage() {
    final image = imageDataUrl?.trim();

    if (image == null || image.isEmpty) {
      return Container(
        color: const Color(0xFFDDE7F5),
        child: Center(
          child: Icon(
            Icons.add_photo_alternate_outlined,
            size: 34.sp,
            color: const Color(0xFF64748B),
          ),
        ),
      );
    }

    if (image.startsWith('data:image')) {
      try {
        return Image.memory(
          base64Decode(image.split(',').last),
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
        );
      } catch (_) {
        return Container(
          color: const Color(0xFFDDE7F5),
          child: const Icon(Icons.broken_image_outlined),
        );
      }
    }

    return Image.network(
      image,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, __, ___) {
        return Container(
          color: const Color(0xFFDDE7F5),
          child: const Icon(Icons.broken_image_outlined),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 150.w,
        height: 124.h,
        margin: EdgeInsets.only(right: 8.w),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8.r),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _buildImage(),
            Positioned(
              top: 8.h,
              left: 8.w,
              child: Container(
                width: 30.w,
                height: 30.w,
                decoration: BoxDecoration(
                  color: context.colorScheme.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  '${index + 1}',
                  style: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            Positioned(
              top: 8.h,
              right: 8.w,
              child: GestureDetector(
                onTap: onRemove,
                child: Container(
                  width: 28.w,
                  height: 28.w,
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.45),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close,
                    size: 18.sp,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 34.h,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.75),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: 10.w,
              right: 10.w,
              bottom: 9.h,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15.sp,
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

class _SafeAssetThumbnail extends StatelessWidget {
  final AssetEntity asset;

  const _SafeAssetThumbnail({
    required this.asset,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List?>(
      future: asset.thumbnailDataWithSize(
        const ThumbnailSize.square(300),
        format: ThumbnailFormat.jpeg,
      ),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            color: context.colorScheme.surfaceContainerHighest,
          );
        }

        final bytes = snapshot.data;

        if (bytes == null || bytes.isEmpty) {
          return Container(
            color: context.colorScheme.surfaceContainerHighest,
            child: const Icon(Icons.broken_image_outlined),
          );
        }

        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) {
            return Container(
              color: context.colorScheme.surfaceContainerHighest,
              child: const Icon(Icons.broken_image_outlined),
            );
          },
        );
      },
    );
  }
}