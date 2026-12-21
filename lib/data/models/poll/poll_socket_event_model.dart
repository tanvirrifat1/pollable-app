import 'poll_feed_response_model.dart';
import 'poll_of_day_response_model.dart';

class PollSocketEventModel {
  final PollFeedResponseModel? feed;
  final PollOfDayResponseModel? pollOfDay;

  PollSocketEventModel({
    this.feed,
    this.pollOfDay,
  });

  factory PollSocketEventModel.fromJson(Map<String, dynamic> json) {
    final type = (json['type'] ?? '').toString();

    if (type == 'feed') {
      return PollSocketEventModel(
        feed: PollFeedResponseModel.fromJson(json),
      );
    }

    if (type == 'poll_of_the_day') {
      return PollSocketEventModel(
        pollOfDay: PollOfDayResponseModel.fromJson(json),
      );
    }

    throw 'Unsupported socket event type';
  }

  bool get isFeed => feed != null;
  bool get isPollOfDay => pollOfDay != null;
}