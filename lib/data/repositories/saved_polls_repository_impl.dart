import '../../domain/repositories/saved_polls_repository.dart';
import '../providers/saved_polls_provider.dart';

class SavedPollsRepositoryImpl implements SavedPollsRepository {
  final SavedPollsProvider provider;

  SavedPollsRepositoryImpl({required this.provider});

  @override
  Future<List<dynamic>> getSavedPolls() {
    return provider.getSavedPolls();
  }
}