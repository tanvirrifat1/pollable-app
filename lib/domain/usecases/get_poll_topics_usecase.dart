import '../entities/create_poll/poll_topic_entity.dart';
import '../repositories/create_poll_repository.dart';

class GetPollTopicsUsecase {
  final CreatePollRepository repository;

  GetPollTopicsUsecase(this.repository);

  Future<List<PollTopicEntity>> call() async {
    return repository.getTopics();
  }
}