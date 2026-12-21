import '../entities/create_poll/draft_poll_entity.dart';
import '../repositories/create_poll_repository.dart';

class GetMyDraftPollsUsecase {
  final CreatePollRepository repository;

  GetMyDraftPollsUsecase(this.repository);

  Future<List<DraftPollEntity>> call({
    int limit = 20,
    int offset = 0,
  }) {
    return repository.getMyDrafts(
      limit: limit,
      offset: offset,
    );
  }
}