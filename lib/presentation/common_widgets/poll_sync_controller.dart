import 'package:get/get.dart';

class PollSyncController extends GetxController {
  final Map<int, dynamic> _updatedPolls = {};

  void updatePoll(dynamic poll) {
    _updatedPolls[poll.id] = poll;
    update(); // notify listeners
  }

  dynamic getUpdatedPoll(int id) {
    return _updatedPolls[id];
  }

  final RxSet<int> _deletedPollIds = <int>{}.obs;

  bool isPollDeleted(int pollId) => _deletedPollIds.contains(pollId);

  void removePoll(int pollId) {
    _deletedPollIds.add(pollId);
    update();
  }
}