import '../entities/profile/privacy_policy_entity.dart';
import '../repositories/profile_repository.dart';

class GetPrivacyPolicyUsecase {
  final ProfileRepository repository;

  GetPrivacyPolicyUsecase(this.repository);

  Future<PrivacyPolicyEntity> call() async {
    return await repository.getPrivacyPolicy();
  }
}