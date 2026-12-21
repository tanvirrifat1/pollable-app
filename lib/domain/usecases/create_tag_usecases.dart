import '../repositories/create_poll_repository.dart';

class CreateTagUsecase {
  final CreatePollRepository repository;

  CreateTagUsecase(this.repository);

  Future<bool> call({
    required int pollId,
    List<int>? userIds,
  }) async {
    return repository.createTag(
      pollId: pollId,
      userIds: userIds,
    );
  }
}