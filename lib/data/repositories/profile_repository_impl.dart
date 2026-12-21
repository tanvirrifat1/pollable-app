import 'dart:io';

import '../../domain/entities/profile/my_poll_entity.dart';
import '../../domain/entities/profile/privacy_policy_entity.dart';
import '../../domain/entities/profile/terms_conditions_entity.dart';
import '../../domain/repositories/profile_repository.dart';
import '../models/profile/my_poll_model_mapper.dart';
import '../models/profile/onboard_request_model.dart';
import '../models/profile/onboard_response_model.dart';
import '../models/profile/privacy_policy_response_model.dart';
import '../models/profile/profile_response_model.dart';
import '../models/profile/terms_conditions_response_model.dart';
import '../models/profile/topic_model.dart';
import '../models/profile/topics_response_model.dart';
import '../models/profile/update_interests_request_model.dart';
import '../models/profile/update_interests_response_model.dart';
import '../providers/profile_provider.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  final ProfileProvider profileProvider;

  ProfileRepositoryImpl({
    required this.profileProvider,
  });

  @override
  Future<List<TopicModel>> getTopics() async {
    final response = await profileProvider.getTopics();
    final body = response.body;

    if (body is Map<String, dynamic>) {
      if (response.isOk && body['success'] == true) {
        return TopicsResponseModel.fromJson(body).data;
      }
      throw (body['message'] ?? 'Failed to fetch topics').toString();
    }

    throw 'Invalid server response';
  }

  @override
  Future<OnboardResponseModel> onboard({
    String? dateOfBirth,
    String? gender,
    String? ethnicity,
    String? biodata,
    List<int>? topics,
    dynamic image,
  }) async {
    final response = await profileProvider.onboard(
      OnboardRequestModel(
        dateOfBirth: dateOfBirth,
        gender: gender,
        ethnicity: ethnicity,
        biodata: biodata,
        topics: topics,
        image: image is File ? image : null,
      ),
    );

    final body = response.body;

    if (body is Map<String, dynamic>) {
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          body['success'] == true) {
        return OnboardResponseModel.fromJson(body);
      }
      throw (body['message'] ?? 'Onboarding failed').toString();
    }

    throw 'Invalid server response';
  }

  @override
  Future<UpdateInterestsResponseModel> updateInterests({
    required List<int> topics,
  }) async {
    final response = await profileProvider.updateInterests(
      UpdateInterestsRequestModel(topics: topics),
    );

    final body = response.body;

    if (body is Map<String, dynamic>) {
      if (response.isOk && body['success'] == true) {
        return UpdateInterestsResponseModel.fromJson(body);
      }
      throw (body['message'] ?? 'Failed to update interests').toString();
    }

    throw 'Invalid server response';
  }

  @override
  Future<ProfileDataModel> getProfile() async {
    final response = await profileProvider.getProfile();
    final body = response.body;

    if (body is Map<String, dynamic>) {
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          body['success'] == true) {
        return ProfileDataModel.fromJson(body['data']);
      }
      throw (body['message'] ?? 'Failed to fetch profile').toString();
    }

    throw 'Invalid server response';
  }

  @override
  Future<ProfileDataModel> updateProfile({
    required String email,
    required String dateOfBirth,
    required String gender,
    required String ethnicity,
    required String biodata,
    File? image,
  }) async {
    final response = await profileProvider.updateProfile(
      email: email,
      dateOfBirth: dateOfBirth,
      gender: gender,
      ethnicity: ethnicity,
      biodata: biodata,
      image: image,
    );

    final body = response.body;

    if (body is Map<String, dynamic>) {
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          body['success'] == true) {
        return ProfileDataModel.fromJson(body['data']);
      }
      throw _firstFieldError(body) ??
          (body['message'] ?? 'Failed to update profile').toString();
    }

    if (response.statusCode == null) {
      throw 'Could not connect to the server. Please try again.';
    }
    throw 'Invalid server response';
  }

  @override
  Future<void> deleteProfile({required String password, String? reason}) async {
    final response = await profileProvider.deleteProfile(
      password: password,
      reason: reason,
    );
    final body = response.body;

    if (body is Map<String, dynamic>) {
      if ((response.statusCode == 200 || response.statusCode == 204) &&
          body['success'] == true) {
        return;
      }

      throw (body['message'] ?? 'Failed to delete profile').toString();
    }

    if (response.statusCode == 204) {
      return;
    }

    throw 'Invalid server response';
  }

  @override
  Future<TermsConditionsEntity> getTermsConditions() async {
    final response = await profileProvider.getTermsConditions();
    _ensurePageFound(response, 'Terms and conditions are not available yet.');
    return TermsConditionsResponseModel.fromJson(response);
  }

  @override
  Future<PrivacyPolicyEntity> getPrivacyPolicy() async {
    final response = await profileProvider.getPrivacyPolicy();
    _ensurePageFound(response, 'Privacy policy is not available yet.');
    return PrivacyPolicyResponseModel.fromJson(response);
  }

  @override
  Future<List<MyPollEntity>> getMyPolls() async {
    final result = await profileProvider.getMyPolls();
    return result.map((e) => e.toEntity()).toList();
  }

  @override
  Future<bool> updateAccountPrivacy({
    required bool isPrivate,
  }) async {
    final response = await profileProvider.updateAccountPrivacy(
      isPrivate: isPrivate,
    );

    return response['data']?['is_private'] == true;
  }

  @override
  Future<bool> getNotificationSettings() async {
    final response = await profileProvider.getAccountSettings();
    return response['data']?['notification_on'] == true;
  }

  @override
  Future<bool> updateNotificationSettings({
    required bool notificationOn,
  }) async {
    final response = await profileProvider.updateNotificationSettings(
      notificationOn: notificationOn,
    );
    return response['data']?['notification_on'] == true;
  }

  /// First validation message from an ApiResponse error, e.g.
  /// {error: {details: {email: ["Enter a valid email address."]}}}.
  String? _firstFieldError(Map<String, dynamic> body) {
    final error = body['error'];
    final details = error is Map ? error['details'] : null;
    if (details is! Map || details.isEmpty) return null;
    final value = details.values.first;
    if (value is List && value.isNotEmpty) return value.first.toString();
    if (value is String && value.isNotEmpty) return value;
    return null;
  }

  /// The pages endpoints answer 404 `{success: false}` when no content has
  /// been added in the admin yet; surface that instead of an empty page.
  void _ensurePageFound(dynamic response, String fallback) {
    if (response is Map && response['success'] == true) return;
    if (response is Map && response['success'] == false) {
      final message = (response['message'] ?? '').toString();
      throw message.toLowerCase().contains('not found') || message.isEmpty
          ? fallback
          : message;
    }
    throw 'Could not load this page. Please try again.';
  }
}