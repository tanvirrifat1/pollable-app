import 'dart:io';

import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../data/models/profile/topic_model.dart';
import '../../../data/providers/profile_provider.dart';
import '../../../services/secure_storage_service.dart';
import '../../../domain/usecases/get_topics_usecase.dart';
import '../../../domain/usecases/onboard_usecase.dart';
import '../../../domain/usecases/update_interests_usecase.dart';

class OnboardingController extends GetxController {
  final OnboardUseCase onboardUseCase;
  final GetTopicsUseCase getTopicsUseCase;
  final UpdateInterestsUseCase updateInterestsUseCase;

  OnboardingController({
    required this.onboardUseCase,
    required this.getTopicsUseCase,
    required this.updateInterestsUseCase,
  });

  final selectedBirthDate = Rxn<DateTime>();
  final selectedGender = RxnString();
  final selectedEthnicity = RxnString();

  final biodata = ''.obs;
  final selectedImage = Rxn<File>();

  final topics = <TopicModel>[].obs;
  final selectedTopicIds = <int>[].obs;

  final isTopicsLoading = false.obs;
  final isSubmitting = false.obs;
  final submitSuccess = false.obs;

  String? validateInfoStep() {
    if (selectedBirthDate.value == null ||
        selectedGender.value == null ||
        selectedEthnicity.value == null) {
      return 'Please complete all fields';
    }
    return null;
  }

  void setBio(String value) {
    biodata.value = value;
  }

  void setImage(File file) {
    selectedImage.value = file;
  }

  void toggleTopic(int id) {
    if (selectedTopicIds.contains(id)) {
      selectedTopicIds.remove(id);
    } else {
      selectedTopicIds.add(id);
    }
  }

  Future<void> fetchTopics() async {
    try {
      isTopicsLoading.value = true;
      final result = await getTopicsUseCase();
      topics.assignAll(result);
    } catch (_) {
      topics.clear();
    } finally {
      isTopicsLoading.value = false;
    }
  }

  /// Preselects the user's saved interests (edit mode from the profile),
  /// so saving doesn't wipe topics they didn't touch.
  Future<void> loadMyInterests() async {
    try {
      final provider = Get.isRegistered<ProfileProvider>()
          ? Get.find<ProfileProvider>()
          : ProfileProvider(
              secureStorageService: Get.isRegistered<SecureStorageService>()
                  ? Get.find<SecureStorageService>()
                  : SecureStorageService(),
            );
      final ids = await provider.getMyInterestTopicIds();
      selectedTopicIds.assignAll(ids);
    } catch (_) {
      // Keep whatever is selected; the user can still pick topics.
    }
  }

  Future<String?> submitOnboarding(bool isEdit) async {
    submitSuccess.value = false;

    if (!isEdit) {
      final infoValidation = validateInfoStep();
      if (infoValidation != null) {
        return infoValidation;
      }
    }

    // Interests can be skipped during onboarding (the interest screen has a
    // Skip button); they are only mandatory when editing them later.
    if (isEdit && selectedTopicIds.isEmpty) {
      return 'Please select at least one interest';
    }

    try {
      isSubmitting.value = true;

      if (!isEdit) {
        await onboardUseCase(
          dateOfBirth: DateFormat('yyyy-MM-dd').format(selectedBirthDate.value!),
          gender: selectedGender.value!.toLowerCase(),
          ethnicity: selectedEthnicity.value!.toLowerCase(),
          biodata: biodata.value.trim(),
          topics: selectedTopicIds.toList(),
          image: selectedImage.value,
        );
      }

      if (selectedTopicIds.isEmpty) {
        submitSuccess.value = true;
        return 'Onboarding completed successfully.';
      }

      final interestsResult = await updateInterestsUseCase(
        topics: selectedTopicIds.toList(),
      );

      submitSuccess.value = true;
      return interestsResult.message;
    } catch (e) {
      submitSuccess.value = false;
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isSubmitting.value = false;
    }
  }
}