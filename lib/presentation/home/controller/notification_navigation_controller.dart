import 'package:get/get.dart';

class NotificationNavigationController extends GetxController {
  final RxnInt targetPollId = RxnInt();
  final RxInt requestVersion = 0.obs;

  void openPollFromNotification(int pollId) {
    targetPollId.value = pollId;
    requestVersion.value++;
  }

  void clearTargetPoll() {
    targetPollId.value = null;
  }
}