import '../entities/create_poll/poll_insights_entity.dart';
import '../repositories/create_poll_repository.dart';

class GetPollInsightsUsecase {
  final CreatePollRepository repository;

  GetPollInsightsUsecase(this.repository);

  Future<PollInsightsEntity> call({
    required int pollId,
  }) async {
    return repository.getPollInsights(pollId: pollId);
  }
}