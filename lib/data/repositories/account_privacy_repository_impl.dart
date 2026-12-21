import '../../domain/entities/profile/account_privacy_entity.dart';
import '../../domain/repositories/account_privacy_repository.dart';
import '../models/profile/update_privacy_response_model.dart';
import '../providers/account_privacy_provider.dart';

class AccountPrivacyRepositoryImpl implements AccountPrivacyRepository {
  final AccountPrivacyProvider accountPrivacyProvider;

  AccountPrivacyRepositoryImpl({
    required this.accountPrivacyProvider,
  });

  @override
  Future<AccountPrivacyEntity> updateAccountPrivacy({
    required bool isPrivate,
  }) async {
    final response = await accountPrivacyProvider.updateAccountPrivacy(
      isPrivate: isPrivate,
    );

    return UpdatePrivacyResponseModel.fromJson(response);
  }
}