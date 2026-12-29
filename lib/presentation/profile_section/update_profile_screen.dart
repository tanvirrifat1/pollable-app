import 'package:davebarzz/config/user_choices.dart';
import 'package:country_picker/country_picker.dart';
import 'package:davebarzz/config/context_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:photo_manager_image_provider/photo_manager_image_provider.dart';

import '../../config/colors.dart';
import '../../config/utils.dart';
import '../../data/providers/profile_provider.dart';
import '../../data/repositories/profile_repository_impl.dart';
import '../../domain/usecases/delete_profile_usecase.dart';
import '../../domain/usecases/get_notification_settings_usecase.dart';
import '../../domain/usecases/get_profile_usecase.dart';
import '../../domain/usecases/update_account_privacy_usecase.dart';
import '../../domain/usecases/update_notification_settings_usecase.dart';
import '../../domain/usecases/update_profile_usecase.dart';
import '../../gen/assets.gen.dart';
import '../../services/secure_storage_service.dart';
import 'controller/profile_controller.dart';

class UpdateProfileScreen extends StatefulWidget {
  const UpdateProfileScreen({super.key});

  @override
  State<UpdateProfileScreen> createState() => _UpdateProfileScreenState();
}

class _UpdateProfileScreenState extends State<UpdateProfileScreen> {
  final ScrollController _galleryScrollController = ScrollController();

  late Country country;
  late final ProfileController controller;

  void showPicker() {
    showCountryPicker(
      context: context,
      onSelect: (country) {
        setState(() {
          this.country = country;
        });
      },
    );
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
                            await controller.selectGalleryAsset(asset);

                            if (!mounted) return;

                            if (controller.selectedImageFile.value != null) {
                              Navigator.pop(context);
                            }
                          },
                          child: Obx(() {
                            final isSelected =
                                controller.selectedGalleryAsset.value?.id ==
                                    asset.id;

                            return Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRRect(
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
                                if (isSelected)
                                  Container(
                                    decoration: BoxDecoration(
                                      borderRadius:
                                      BorderRadius.circular(12.r),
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

  ProfileController _initController() {
    if (Get.isRegistered<ProfileController>()) {
      return Get.find<ProfileController>();
    }

    final provider = ProfileProvider(
      secureStorageService: SecureStorageService(),
    );

    final repository = ProfileRepositoryImpl(
      profileProvider: provider,
    );

    return Get.put(
      ProfileController(
        getProfileUseCase: GetProfileUseCase(repository: repository),
        updateProfileUseCase: UpdateProfileUseCase(repository: repository),
        deleteProfileUseCase: DeleteProfileUseCase(repository: repository),
        updateAccountPrivacyUseCase: UpdateAccountPrivacyUseCase(repository: repository),
        getNotificationSettingsUseCase: GetNotificationSettingsUseCase(repository: repository),
        updateNotificationSettingsUseCase: UpdateNotificationSettingsUseCase(repository: repository),
      ),
    );
  }

  @override
  void initState() {
    super.initState();

    controller = _initController();

    country = CountryParser.parse('US');

    _loadProfileAndSetCountry();

    _galleryScrollController.addListener(() {
      if (_galleryScrollController.position.pixels >=
          _galleryScrollController.position.maxScrollExtent - 300) {
        controller.loadMoreImagesFromSelectedAlbum();
      }
    });
  }

  Country _getCountryFromPhoneNumber(String phoneNumber) {
    final cleanedPhone = phoneNumber.trim();

    if (cleanedPhone.isEmpty || !cleanedPhone.startsWith('+')) {
      return CountryParser.parse('US'); // fallback only
    }

    final allCountries = CountryService().getAll();

    final matchedCountries = allCountries.where((country) {
      return cleanedPhone.startsWith('+${country.phoneCode}');
    }).toList();

    if (matchedCountries.isEmpty) {
      return CountryParser.parse('US'); // fallback only
    }

    // Important: pick the longest phone code first
    // Example: +1, +1242, +1264 etc.
    matchedCountries.sort(
          (a, b) => b.phoneCode.length.compareTo(a.phoneCode.length),
    );

    return matchedCountries.first;
  }

  Future<void> _loadProfileAndSetCountry() async {
    if (controller.profile.value == null) {
      await controller.fetchProfile();
    }

    if (!mounted) return;

    setState(() {
      country = _getCountryFromPhoneNumber(
        controller.phoneController.text,
      );
    });
  }

  String _formatBirthDate(DateTime? birthDate) {
    if (birthDate == null) return "Select date";
    return "${birthDate.month.toString().padLeft(2, '0')}.${birthDate.day.toString().padLeft(2, '0')}.${birthDate.year % 100}";
  }

  @override
  void dispose() {
    _galleryScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
          () => Scaffold(
        appBar: AppBar(
          leading: IconButton(
            onPressed: () => context.screenPop(),
            icon: const Icon(Icons.arrow_back_ios_new),
          ),
          title: Text("My Profile", style: ContextExtension(context).textTheme.headlineMedium),
          centerTitle: true,
          backgroundColor: context.colorScheme.surface,
          scrolledUnderElevation: 0,
        ),
        body: SafeArea(
          top: false,
          bottom: true,
          child: controller.isLoading.value
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
            child: Column(
              children: [
                Divider(color: context.colorScheme.outline),
                Padding(
                  padding: EdgeInsets.only(
                    left: 14.w,
                    right: 14.w,
                    bottom: 16.h,
                    top: 16.h,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: GestureDetector(
                          onTap: _openGalleryBottomSheet,
                          child: Obx(() {
                            final file = controller.selectedImageFile.value;

                            return CircleAvatar(
                              radius: 68.r,
                              backgroundImage: file != null
                                  ? FileImage(file)
                                  : controller.fullImageUrl.isNotEmpty
                                  ? NetworkImage(controller.fullImageUrl) as ImageProvider
                                  : AssetImage(Assets.images.dummyProfileImageLogo),
                            );
                          }),
                        ),
                      ),
                      verticalSpace(28),

                      Text("Bio", style: ContextExtension(context).textTheme.labelMedium),
                      verticalSpace(8),
                      TextField(
                        controller: controller.bioController,
                        maxLines: 4,
                        cursorColor: context.colorScheme.onSurface,
                        decoration: InputDecoration(
                          hintText: "Write a short bio about yourself",
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding: const EdgeInsets.all(16),
                        ),
                      ),

                      verticalSpace(20),
                      Text("Name", style: ContextExtension(context).textTheme.labelMedium),
                      verticalSpace(8),
                      TextField(
                        controller: controller.nameController,
                        readOnly: true,
                        cursorColor: context.colorScheme.onSurface,
                        decoration: InputDecoration(
                          hintText: "John Doe",
                          hintStyle: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                            color: context.colorScheme.onSurface.withAlpha(
                              ContextExtension(context).isDarkMode ? 60 : 150,
                            ),
                          ),
                        ),
                      ),

                      verticalSpace(20),
                      Text("Email", style: ContextExtension(context).textTheme.labelMedium),
                      verticalSpace(8),
                      TextField(
                        controller: controller.emailController,
                        cursorColor: context.colorScheme.onSurface,
                        decoration: InputDecoration(
                          hintText: "Enter your email",
                          hintStyle: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                            color: context.colorScheme.onSurface.withAlpha(
                              ContextExtension(context).isDarkMode ? 60 : 150,
                            ),
                          ),
                          prefixIcon: const Icon(Icons.email),
                        ),
                      ),

                      verticalSpace(20),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Phone", style: ContextExtension(context).textTheme.labelMedium),
                          verticalSpace(8),
                          Row(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  border: Border.all(color: context.colorScheme.outline),
                                  borderRadius: BorderRadius.circular(10.r),
                                ),
                                padding: const EdgeInsets.only(
                                  top: 10,
                                  bottom: 10,
                                  left: 10,
                                  right: 5,
                                ),
                                child: InkWell(
                                  onTap: showPicker,
                                  child: Row(
                                    children: [
                                      Text(
                                        country.flagEmoji,
                                        style: ContextExtension(context).textTheme.headlineLarge,
                                      ),
                                      horizontalSpace(6),
                                      const Icon(Icons.keyboard_arrow_down_rounded),
                                    ],
                                  ),
                                ),
                              ),
                              horizontalSpace(10),
                              Expanded(
                                child: TextField(
                                  controller: controller.phoneController,
                                  readOnly: true,
                                  cursorColor: context.colorScheme.onSurface,
                                  decoration: InputDecoration(
                                    hintText: "019xxxx",
                                    hintStyle: ContextExtension(context).textTheme.bodyMedium?.copyWith(
                                      color: context.colorScheme.onSurface.withAlpha(
                                        ContextExtension(context).isDarkMode ? 60 : 150,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),

                          verticalSpace(20),
                          Text("Birth Date", style: ContextExtension(context).textTheme.labelMedium),
                          verticalSpace(8),
                          GestureDetector(
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate: controller.birthDate ?? DateTime(2000),
                                firstDate: DateTime(1900),
                                lastDate: DateTime(2100),
                              );
                              if (picked != null) {
                                setState(() {
                                  controller.birthDate = picked;
                                });
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade400),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(_formatBirthDate(controller.birthDate)),
                                  const Icon(Icons.calendar_month_outlined),
                                ],
                              ),
                            ),
                          ),

                          verticalSpace(20),
                          Text("Gender", style: ContextExtension(context).textTheme.labelMedium),
                          verticalSpace(8),
                          DropdownButtonFormField<String>(
                            dropdownColor: context.colorScheme.secondaryContainer,
                            hint: const Text("Select one"),
                            value: controller.gender,
                            icon: const Icon(Icons.keyboard_arrow_down_outlined),
                            decoration: InputDecoration(
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            items: UserChoices.genders.entries.map((g) {
                              return DropdownMenuItem<String>(
                                value: g.key,
                                child: Text(g.value),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setState(() {
                                controller.gender = val;
                              });
                            },
                          ),

                          verticalSpace(20),
                          Text("Ethnicity", style: ContextExtension(context).textTheme.labelMedium),
                          verticalSpace(8),
                          DropdownButtonFormField<String>(
                            dropdownColor: context.colorScheme.secondaryContainer,
                            hint: const Text("Select one"),
                            value: controller.ethnicity,
                            icon: const Icon(Icons.keyboard_arrow_down_outlined),
                            decoration: InputDecoration(
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            isExpanded: true,
                            items: UserChoices.ethnicities.entries.map((e) {
                              return DropdownMenuItem<String>(
                                value: e.key,
                                child: Text(e.value, overflow: TextOverflow.ellipsis),
                              );
                            }).toList(),
                            onChanged: (val) {
                              setState(() {
                                controller.ethnicity = val;
                              });
                            },
                          ),

                          verticalSpace(20),
                          Container(
                            margin: EdgeInsets.only(bottom: 10.h),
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
                              onPressed: controller.isUpdating.value
                                  ? null
                                  : () async {
                                await controller.updateProfile();
                                if (mounted) {
                                  context.screenPop();
                                }
                              },
                              child: Text(
                                controller.isUpdating.value ? "Updating..." : "Update",
                                style: const TextStyle(
                                  fontSize: 18,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}