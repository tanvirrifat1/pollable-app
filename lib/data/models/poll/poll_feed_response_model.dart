import 'poll_model.dart';

class PollFeedResponseModel {
  final List<PollModel> polls;
  final int offset;
  final int limit;
  final bool hasMore;

  PollFeedResponseModel({
    required this.polls,
    required this.offset,
    required this.limit,
    required this.hasMore,
  });

  factory PollFeedResponseModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'];

    if (data is! Map<String, dynamic>) {
      throw 'Invalid feed response';
    }

    return PollFeedResponseModel(
      polls: (data['polls'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(PollModel.fromJson)
          .toList(),
      offset: _toInt(data['offset']),
      limit: _toInt(data['limit']),
      hasMore: data['has_more'] == true,
    );
  }

  static int _toInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}