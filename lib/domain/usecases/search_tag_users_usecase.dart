import '../entities/create_poll/tag_user_entity.dart';
import '../repositories/create_poll_repository.dart';

class SearchTagUsersUsecase {
  final CreatePollRepository repository;

  SearchTagUsersUsecase(this.repository);

  Future<List<TagUserEntity>> call({
    required String search,
    int page = 1,
    int pageSize = 20,
  }) async {
    return repository.getUsers(
      search: search,
      page: page,
      pageSize: pageSize,
    );
  }
}