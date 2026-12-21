import '../repositories/poll_repository.dart';

class GetPollFeedUseCase {
  final PollRepository pollRepository;

  GetPollFeedUseCase({
    required this.pollRepository,
  });

  void call({
    required int limit,
    required int offset,
  }) {
    pollRepository.getFeed(
      limit: limit,
      offset: offset,
    );
  }
}