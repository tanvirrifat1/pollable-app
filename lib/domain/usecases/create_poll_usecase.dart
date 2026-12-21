import '../entities/create_poll/create_poll_entity.dart';
import '../repositories/create_poll_repository.dart';

class CreatePollUsecase {
  final CreatePollRepository repository;

  CreatePollUsecase(this.repository);

  Future<CreatePollEntity> call({
    required String title,
    required int duration,
    required bool allowComment,
    required String privacy,
    required bool isAnonymous,
    required bool isDraft,
    required List<Map<String, dynamic>> options,
    required List<int> topics,
    required List<String> tags,
    String? image,
  }) async {
    return repository.createPoll(
      title: title,
      duration: duration,
      allowComment: allowComment,
      privacy: privacy,
      isAnonymous: isAnonymous,
      isDraft: isDraft,
      options: options,
      topics: topics,
      tags: tags,
      image: image,
    );
  }
}