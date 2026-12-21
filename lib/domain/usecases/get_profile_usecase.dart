import '../../data/models/profile/profile_response_model.dart';
import '../repositories/profile_repository.dart';

class GetProfileUseCase {
  final ProfileRepository repository;

  GetProfileUseCase({required this.repository});

  Future<ProfileDataModel> call() async {
    return await repository.getProfile();
  }
}