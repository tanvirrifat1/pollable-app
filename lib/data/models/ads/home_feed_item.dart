import '../poll/poll_model.dart';
import 'ad_model.dart';

enum HomeFeedItemType {
  poll,
  ad,
}

class HomeFeedItem {
  final HomeFeedItemType type;
  final PollModel? poll;
  final AdModel? ad;
  final int pollIndex;

  const HomeFeedItem._({
    required this.type,
    this.poll,
    this.ad,
    this.pollIndex = -1,
  });

  factory HomeFeedItem.poll({
    required PollModel poll,
    required int pollIndex,
  }) {
    return HomeFeedItem._(
      type: HomeFeedItemType.poll,
      poll: poll,
      pollIndex: pollIndex,
    );
  }

  factory HomeFeedItem.ad({
    required AdModel ad,
  }) {
    return HomeFeedItem._(
      type: HomeFeedItemType.ad,
      ad: ad,
    );
  }

  bool get isPoll => type == HomeFeedItemType.poll;

  bool get isAd => type == HomeFeedItemType.ad;
}