import '../entities/create_poll/shared_poll_details_entity.dart';
import '../repositories/create_poll_repository.dart';

class GetSharedPollDetailsUsecase {
  final CreatePollRepository repository;

  GetSharedPollDetailsUsecase(this.repository);

  Future<SharedPollDetailsEntity> call({
    required int pollId,
  }) async {
    return repository.getSharedPollDetails(pollId: pollId);
  }
}