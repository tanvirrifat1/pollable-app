import '../../../domain/entities/create_poll/poll_insights_entity.dart';

class PollInsightsResponseModel extends PollInsightsEntity {
  const PollInsightsResponseModel({
    required super.pollId,
    required super.title,
    required super.votesBreakdown,
    required super.interactionSummary,
    required super.createdAt,
    required super.endDate,
  });

  factory PollInsightsResponseModel.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] as Map<String, dynamic>? ?? {});

    return PollInsightsResponseModel(
      pollId: data['poll_id'] ?? 0,
      title: (data['title'] ?? '').toString(),
      votesBreakdown: ((data['votes_breakdown'] as List?) ?? [])
          .whereType<Map<String, dynamic>>()
          .map(
            (e) => PollInsightOptionEntity(
          optionId: e['option_id'] ?? 0,
          optionTitle: (e['option_title'] ?? '').toString(),
          votes: e['votes'] ?? 0,
          percentage: (e['percentage'] ?? '0.00%').toString(),
        ),
      )
          .toList(),
      interactionSummary: PollInteractionSummaryEntity(
        votes: data['interaction_summary']?['votes'] ?? 0,
        comments: data['interaction_summary']?['comments'] ?? 0,
        reactions: data['interaction_summary']?['reactions'] ?? 0,
        reports: data['interaction_summary']?['reports'] ?? 0,
        bookmarks: data['interaction_summary']?['bookmarks'] ?? 0,
        shares: data['interaction_summary']?['shares'] ?? 0,
      ),
      createdAt: DateTime.tryParse((data['created_at'] ?? '').toString()),
      endDate: data['end_date']?.toString(),
    );
  }
}