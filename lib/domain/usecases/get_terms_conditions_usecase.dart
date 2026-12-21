import '../entities/profile/terms_conditions_entity.dart';
import '../repositories/profile_repository.dart';

class GetTermsConditionsUsecase {
  final ProfileRepository repository;

  GetTermsConditionsUsecase(this.repository);

  Future<TermsConditionsEntity> call() async {
    return await repository.getTermsConditions();
  }
}