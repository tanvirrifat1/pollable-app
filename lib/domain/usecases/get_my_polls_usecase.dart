import '../entities/profile/my_poll_entity.dart';
import '../repositories/profile_repository.dart';

class GetMyPollsUseCase {
  final ProfileRepository repository;

  GetMyPollsUseCase({required this.repository});

  Future<List<MyPollEntity>> call() {
    return repository.getMyPolls();
  }
}