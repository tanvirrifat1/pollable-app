import '../entities/create_poll/create_poll_entity.dart';
import '../repositories/create_poll_repository.dart';

class UpdatePollUsecase {
  final CreatePollRepository repository;

  UpdatePollUsecase(this.repository);

  Future<CreatePollEntity> call({
    required int pollId,
    required String title,
    required int duration,
    required bool allowComment,
    required String privacy,
    required bool isAnonymous,
    required bool isDraft,
    required List<Map<String, dynamic>> options,
    required List<int> topics,
    required List<String> tags,
    List<int>? taggedPeople,
    String? image,
  }) async {
    return repository.updatePoll(
      pollId: pollId,
      title: title,
      duration: duration,
      allowComment: allowComment,
      privacy: privacy,
      isAnonymous: isAnonymous,
      isDraft: isDraft,
      options: options,
      topics: topics,
      tags: tags,
      taggedPeople: taggedPeople,
      image: image,
    );
  }
}