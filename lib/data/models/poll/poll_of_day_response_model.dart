import 'poll_model.dart';

class PollOfDayResponseModel {
  final PollModel poll;
  final String createdAt;

  PollOfDayResponseModel({
    required this.poll,
    required this.createdAt,
  });

  factory PollOfDayResponseModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'];

    if (data is! Map<String, dynamic>) {
      throw 'Invalid poll of the day response';
    }

    final pollJson = data['poll'];

    if (pollJson is! Map<String, dynamic>) {
      throw 'Invalid poll of the day data';
    }

    return PollOfDayResponseModel(
      poll: PollModel.fromJson(pollJson),
      createdAt: (data['created_at'] ?? '').toString(),
    );
  }
}