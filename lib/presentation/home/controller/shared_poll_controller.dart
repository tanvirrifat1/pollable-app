import 'package:get/get.dart';

import '../../../domain/entities/create_poll/shared_poll_details_entity.dart';
import '../../../domain/usecases/get_shared_poll_details_usecase.dart';

class SharedPollController extends GetxController {
  final GetSharedPollDetailsUsecase getSharedPollDetailsUsecase;

  SharedPollController(this.getSharedPollDetailsUsecase);

  SharedPollDetailsEntity? poll;
  bool isLoading = false;
  String error = '';

  Future<void> fetchSharedPoll({
    required int pollId,
  }) async {
    try {
      isLoading = true;
      error = '';
      update();

      poll = await getSharedPollDetailsUsecase(pollId: pollId);
    } catch (e) {
      error = e.toString();
    } finally {
      isLoading = false;
      update();
    }
  }

  String buildShareLink(int pollId) {
    return 'https://pollableapp.com/poll/$pollId';
  }

  String extractQuestion(String rawTitle) {
    return rawTitle
        .replaceAll(RegExp(r'#[\\w_]+'), '')
        .replaceAll('\n', ' ')
        .replaceAll(RegExp(r'\\s+'), ' ')
        .trim();
  }

  String extractHashtag() {
    if (poll == null) return '';

    final regexMatches = RegExp(r'#[\\w_]+')
        .allMatches(poll!.title)
        .map((e) => e.group(0)!)
        .toList();

    if (regexMatches.isNotEmpty) {
      return regexMatches.join(' ');
    }

    return poll!.tags
        .where((e) => e.trim().isNotEmpty)
        .map((e) => e.startsWith('#') ? e : '#$e')
        .join(' ');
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
}