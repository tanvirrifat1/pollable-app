import 'package:get/get.dart';

import '../../../domain/entities/create_poll/draft_poll_entity.dart';
import '../../../domain/repositories/create_poll_repository.dart';
import '../../../domain/usecases/get_my_draft_polls_usecase.dart';

class AllDraftPollsController extends GetxController {
  final GetMyDraftPollsUsecase getMyDraftPollsUsecase;
  final CreatePollRepository createPollRepository;

  AllDraftPollsController({
    required this.getMyDraftPollsUsecase,
    required this.createPollRepository,
  });

  final List<DraftPollEntity> drafts = [];
  final Set<int> deletingDraftIds = <int>{};
  final Set<int> publishingDraftIds = <int>{};

  bool isLoading = true;
  String? errorMessage;

  @override
  void onInit() {
    super.onInit();
    fetchDrafts();
  }

  Future<void> fetchDrafts() async {
    isLoading = true;
    errorMessage = null;
    update();

    try {
      final result = await getMyDraftPollsUsecase(
        limit: 20,
        offset: 0,
      );

      drafts
        ..clear()
        ..addAll(result);
    } catch (e) {
      errorMessage = e.toString();
    } finally {
      isLoading = false;
      update();
    }
  }

  Future<bool> deleteDraftPoll({
    required int pollId,
  }) async {
    if (deletingDraftIds.contains(pollId)) return false;

    deletingDraftIds.add(pollId);
    update();

    try {
      final success = await createPollRepository.deletePoll(
        pollId: pollId,
      );

      if (success) {
        drafts.removeWhere((e) => e.id == pollId);
      }

      return success;
    } catch (_) {
      return false;
    } finally {
      deletingDraftIds.remove(pollId);
      update();
    }
  }

  Future<bool> publishDraft({
    required int pollId,
  }) async {
    if (publishingDraftIds.contains(pollId)) return false;

    publishingDraftIds.add(pollId);
    update();

    try {
      final success = await createPollRepository.publishDraft(pollId: pollId);
      if (success) {
        drafts.removeWhere((e) => e.id == pollId);
      }
      return success;
    } catch (_) {
      return false;
    } finally {
      publishingDraftIds.remove(pollId);
      update();
    }
  }

  bool isPublishingDraft(int pollId) {
    return publishingDraftIds.contains(pollId);
  }

  bool isDeletingDraft(int pollId) {
    return deletingDraftIds.contains(pollId);
  }

  String timeAgo(DateTime? dateTime) {
    if (dateTime == null) return '';

    final now = DateTime.now().toUtc();
    final diff = now.difference(dateTime.toUtc());

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m Ago';
    if (diff.inHours < 24) return '${diff.inHours}h Ago';
    if (diff.inDays < 7) return '${diff.inDays}d Ago';
    return '${(diff.inDays / 7).floor()}w Ago';
  }

  String hashtagsFromTags(List<DraftPollTagEntity> tags) {
    return tags
        .map((e) => e.title.trim())
        .where((e) => e.isNotEmpty)
        .map((e) => e.startsWith('#') ? e : '#$e')
        .join(' ');
  }

  bool isImagePoll(DraftPollEntity poll) {
    if (poll.pollType == 'multiple_images') return true;

    final hasOptionImage = poll.options.any(
          (e) => (e.image ?? '').isNotEmpty,
    );

    return hasOptionImage;
  }

  bool isImageTextPoll(DraftPollEntity poll) {
    return poll.pollType == 'single_image';
  }

  bool isTextPoll(DraftPollEntity poll) {
    return poll.pollType == 'text_only';
  }

  @override
  void onClose() {
    createPollRepository.disconnectDraftSocket();
    super.onClose();
  }
}