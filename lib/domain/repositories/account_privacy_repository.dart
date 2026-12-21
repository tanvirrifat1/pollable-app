import '../entities/profile/account_privacy_entity.dart';

abstract class AccountPrivacyRepository {
  Future<AccountPrivacyEntity> updateAccountPrivacy({
    required bool isPrivate,
  });
}