import 'dart:io';

import '../../data/models/profile/onboard_response_model.dart';
import '../../data/models/profile/profile_response_model.dart';
import '../../data/models/profile/topic_model.dart';
import '../../data/models/profile/update_interests_response_model.dart';
import '../entities/profile/my_poll_entity.dart';
import '../entities/profile/privacy_policy_entity.dart';
import '../entities/profile/terms_conditions_entity.dart';

abstract class ProfileRepository {
  Future<List<TopicModel>> getTopics();

  Future<OnboardResponseModel> onboard({
    String? dateOfBirth,
    String? gender,
    String? ethnicity,
    String? biodata,
    List<int>? topics,
    dynamic image,
  });

  Future<UpdateInterestsResponseModel> updateInterests({
    required List<int> topics,
  });

  Future<ProfileDataModel> getProfile();

  Future<ProfileDataModel> updateProfile({
    required String email,
    required String dateOfBirth,
    required String gender,
    required String ethnicity,
    required String biodata,
    File? image,
  });

  Future<void> deleteProfile({required String password, String? reason});

  Future<TermsConditionsEntity> getTermsConditions();

  Future<PrivacyPolicyEntity> getPrivacyPolicy();

  Future<List<MyPollEntity>> getMyPolls();

  Future<bool> updateAccountPrivacy({
    required bool isPrivate,
  });

  Future<bool> getNotificationSettings();
  Future<bool> updateNotificationSettings({
    required bool notificationOn,
  });
}