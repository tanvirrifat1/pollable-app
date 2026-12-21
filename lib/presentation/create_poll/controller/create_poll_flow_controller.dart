import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../data/models/poll/poll_insights_model.dart';
import '../../../data/models/poll/poll_model.dart';
import '../../../data/models/poll/tag_user_model.dart';
import '../../../data/models/poll/topic_item_model.dart';
import '../../../domain/repositories/poll_repository.dart';
import '../../home/controller/home_controller.dart';

enum CreatePollType {
  textOnly,
  singleImage,
  imagePerOption,
}

class CreatePollFlowController extends GetxController {
  final PollRepository pollRepository;

  CreatePollFlowController({
    required this.pollRepository,
  });

  final ImagePicker _imagePicker = ImagePicker();

  final titleController = TextEditingController();
  final expireDaysController = TextEditingController(text: '0');

  final options = <TextEditingController>[].obs;

  final selectedTopics = <TopicItemModel>[].obs;
  final availableTopics = <TopicItemModel>[].obs;

  final searchedUsers = <TagUserModel>[].obs;
  final taggedUsers = <TagUserModel>[].obs;

  final isLoadingTopics = false.obs;
  final isSearchingUsers = false.obs;
  final isPublishing = false.obs;
  final isLoadingInsights = false.obs;

  final allowComments = false.obs;
  final neverExpire = false.obs;
  final selectedViewer = 'Everyone'.obs;
  final createPollType = CreatePollType.textOnly.obs;

  final createdPoll = Rxn<PollModel>();
  final pollInsights = Rxn<PollInsightsModel>();

  final singlePollImagePath = RxnString();
  final optionImagePaths = <String?>[].obs;

  @override
  void onInit() {
    super.onInit();
    resetForType(CreatePollType.textOnly);
  }

  void resetForType(CreatePollType type) {
    createPollType.value = type;
    titleController.clear();
    expireDaysController.text = '0';
    allowComments.value = false;
    neverExpire.value = false;
    selectedViewer.value = 'Everyone';
    selectedTopics.clear();
    searchedUsers.clear();
    taggedUsers.clear();
    createdPoll.value = null;
    pollInsights.value = null;
    singlePollImagePath.value = null;
    optionImagePaths.clear();

    for (final item in options) {
      item.dispose();
    }
    options.clear();

    addOption();
    addOption();
  }

  void addOption() {
    options.add(TextEditingController());
    if (createPollType.value == CreatePollType.imagePerOption) {
      optionImagePaths.add(null);
    }
  }

  void removeOption(int index) {
    if (options.length <= 2) return;

    options[index].dispose();
    options.removeAt(index);

    if (createPollType.value == CreatePollType.imagePerOption &&
        index < optionImagePaths.length) {
      optionImagePaths.removeAt(index);
      optionImagePaths.refresh();
    }
  }

  void removeAllOptions() {
    for (final item in options) {
      item.dispose();
    }
    options.clear();
    optionImagePaths.clear();
    addOption();
    addOption();
  }

  Future<String?> pickSingleImage() async {
    try {
      final file = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (file == null) return null;

      singlePollImagePath.value = file.path;
      update();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> pickOptionImage(int index) async {
    try {
      final file = await _imagePicker.pickImage(source: ImageSource.gallery);
      if (file == null) return null;

      while (optionImagePaths.length <= index) {
        optionImagePaths.add(null);
      }

      optionImagePaths[index] = file.path;
      optionImagePaths.refresh();
      update();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> loadTopics() async {
    try {
      isLoadingTopics.value = true;
      final result = await pollRepository.getPollTopics();
      availableTopics.assignAll(result);
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoadingTopics.value = false;
    }
  }

  void toggleTopic(TopicItemModel topic) {
    final exists = selectedTopics.any((e) => e.id == topic.id);

    if (exists) {
      selectedTopics.removeWhere((e) => e.id == topic.id);
      return;
    }

    if (selectedTopics.length >= 3) return;
    selectedTopics.add(topic);
  }

  void removeSelectedTopic(int id) {
    selectedTopics.removeWhere((e) => e.id == id);
  }

  Future<String?> searchPeople(String query) async {
    try {
      isSearchingUsers.value = true;
      final result = await pollRepository.searchUsers(search: query);

      int? myId;
      if (Get.isRegistered<HomeController>()) {
        myId = Get.find<HomeController>().profile.value?.id;
      }

      searchedUsers.assignAll(
        result.where((user) => user.id != myId).toList(),
      );
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isSearchingUsers.value = false;
    }
  }

  void toggleTaggedUser(TagUserModel user) {
    final exists = taggedUsers.any((e) => e.id == user.id);

    if (exists) {
      taggedUsers.removeWhere((e) => e.id == user.id);
    } else {
      taggedUsers.add(user);
    }

    taggedUsers.refresh();
  }

  bool isTagged(int userId) {
    return taggedUsers.any((e) => e.id == userId);
  }

  String _mapPrivacy(String viewer) {
    switch (viewer.toLowerCase()) {
      case 'everyone':
        return 'everyone';
      case 'only following':
        return 'following';
      case 'link only':
        return 'link_only';
      case 'only me':
        return 'only_me';
      default:
        return 'everyone';
    }
  }

  int _resolveDurationMinutes() {
    if (!neverExpire.value) return 0;
    final days = int.tryParse(expireDaysController.text.trim()) ?? 0;
    if (days <= 0) return 0;
    return days * 1440;
  }

  Future<String?> _fileToBase64DataUri(String path) async {
    try {
      final file = File(path);
      if (!await file.exists()) return null;

      final bytes = await file.readAsBytes();
      final base64String = base64Encode(bytes);

      final lower = path.toLowerCase();
      String mimeType = 'image/jpeg';

      if (lower.endsWith('.png')) {
        mimeType = 'image/png';
      } else if (lower.endsWith('.webp')) {
        mimeType = 'image/webp';
      } else if (lower.endsWith('.gif')) {
        mimeType = 'image/gif';
      } else if (lower.endsWith('.heic')) {
        mimeType = 'image/heic';
      } else if (lower.endsWith('.jpg') || lower.endsWith('.jpeg')) {
        mimeType = 'image/jpeg';
      }

      return 'data:$mimeType;base64,$base64String';
    } catch (_) {
      return null;
    }
  }

  Future<List<Map<String, dynamic>>> buildOptionsForApi() async {
    final result = <Map<String, dynamic>>[];

    for (int i = 0; i < options.length; i++) {
      String? imageBase64;

      if (createPollType.value == CreatePollType.imagePerOption &&
          i < optionImagePaths.length &&
          optionImagePaths[i] != null &&
          optionImagePaths[i]!.trim().isNotEmpty) {
        imageBase64 = await _fileToBase64DataUri(optionImagePaths[i]!);
      }

      result.add({
        'title': options[i].text.trim(),
        'image': imageBase64,
      });
    }

    return result;
  }

  Future<String?> buildPollImageForApi() async {
    if (createPollType.value != CreatePollType.singleImage) return null;

    final path = singlePollImagePath.value;
    if (path == null || path.trim().isEmpty) return null;

    return await _fileToBase64DataUri(path);
  }

  List<String> extractTagsFromTitle(String text) {
    final regex = RegExp(r'(?:^|\s)#([A-Za-z0-9_]+)');
    return regex
        .allMatches(text)
        .map((m) => m.group(1) ?? '')
        .where((e) => e.trim().isNotEmpty)
        .map((e) => e.trim())
        .toSet()
        .toList();
  }

  List<Map<String, dynamic>> _buildOptions() {
    return List.generate(options.length, (index) {
      return {
        'title': options[index].text.trim(),
        'image': createPollType.value == CreatePollType.imagePerOption
            ? (index < optionImagePaths.length ? optionImagePaths[index] : null)
            : null,
      };
    });
  }

  String? validateBeforeNext() {
    if (titleController.text.trim().isEmpty) {
      return 'Please enter poll title';
    }

    final cleanOptions = options
        .map((e) => e.text.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (cleanOptions.length < 2) {
      return 'Please add at least 2 options';
    }

    if (createPollType.value == CreatePollType.imagePerOption) {
      for (var i = 0; i < cleanOptions.length; i++) {
        if (i >= optionImagePaths.length || optionImagePaths[i] == null) {
          return 'Please add image for each option';
        }
      }
    }

    if (createPollType.value == CreatePollType.singleImage &&
        (singlePollImagePath.value == null ||
            singlePollImagePath.value!.trim().isEmpty)) {
      return 'Please upload a poll image';
    }

    return null;
  }

  Future<String?> publishPoll({bool isDraft = false}) async {
    final validationError = validateBeforeNext();
    if (validationError != null && !isDraft) return validationError;

    try {
      isPublishing.value = true;

      final apiOptions = await buildOptionsForApi();
      final apiPollImage = await buildPollImageForApi();

      final poll = await pollRepository.createPoll(
        title: titleController.text.trim(),
        duration: _resolveDurationMinutes(),
        allowComment: allowComments.value,
        privacy: _mapPrivacy(selectedViewer.value),
        isAnonymous: true,
        isDraft: isDraft,
        options: apiOptions
            .where((e) => (e['title'] as String).trim().isNotEmpty)
            .toList(),
        topics: selectedTopics.map((e) => e.id).toList(),
        tags: extractTagsFromTitle(titleController.text.trim()),
        taggedPeople: taggedUsers.map((e) => e.id).toList(),
        image: apiPollImage,
      );

      createdPoll.value = poll;
      await loadInsights();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isPublishing.value = false;
    }
  }

  Future<String?> loadInsights() async {
    final pollId = createdPoll.value?.id;
    if (pollId == null) return null;

    try {
      isLoadingInsights.value = true;
      pollInsights.value = await pollRepository.getPollInsights(pollId: pollId);
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoadingInsights.value = false;
    }
  }

  @override
  void onClose() {
    titleController.dispose();
    expireDaysController.dispose();
    for (final item in options) {
      item.dispose();
    }
    super.onClose();
  }
}