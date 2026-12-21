import '../../repositories/saved_polls_repository.dart';

class GetSavedPollsUsecase {
  final SavedPollsRepository repository;

  GetSavedPollsUsecase({required this.repository});

  Future<List<dynamic>> call() {
    return repository.getSavedPolls();
  }
}