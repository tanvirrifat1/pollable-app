import '../../data/models/profile/update_interests_response_model.dart';
import '../repositories/profile_repository.dart';

class UpdateInterestsUseCase {
  final ProfileRepository repository;

  UpdateInterestsUseCase({
    required this.repository,
  });

  Future<UpdateInterestsResponseModel> call({
    required List<int> topics,
  }) {
    return repository.updateInterests(topics: topics);
  }
}