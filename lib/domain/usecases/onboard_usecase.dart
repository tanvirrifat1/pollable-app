import '../../data/models/profile/onboard_response_model.dart';
import '../repositories/profile_repository.dart';

class OnboardUseCase {
  final ProfileRepository repository;

  OnboardUseCase({
    required this.repository,
  });

  Future<OnboardResponseModel> call({
    String? dateOfBirth,
    String? gender,
    String? ethnicity,
    String? biodata,
    List<int>? topics,
    dynamic image,
  }) {
    return repository.onboard(
      dateOfBirth: dateOfBirth,
      gender: gender,
      ethnicity: ethnicity,
      biodata: biodata,
      topics: topics,
      image: image,
    );
  }
}