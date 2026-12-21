import '../../data/models/profile/topic_model.dart';
import '../repositories/profile_repository.dart';

class GetTopicsUseCase {
  final ProfileRepository repository;

  GetTopicsUseCase({
    required this.repository,
  });

  Future<List<TopicModel>> call() {
    return repository.getTopics();
  }
}