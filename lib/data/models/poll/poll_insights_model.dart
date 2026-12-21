class PollInsightBreakdownModel {
  final int optionId;
  final String optionTitle;
  final int votes;
  final String percentage;

  PollInsightBreakdownModel({
    required this.optionId,
    required this.optionTitle,
    required this.votes,
    required this.percentage,
  });

  factory PollInsightBreakdownModel.fromJson(Map<String, dynamic> json) {
    return PollInsightBreakdownModel(
      optionId: json['option_id'] is int ? json['option_id'] : int.tryParse('${json['option_id']}') ?? 0,
      optionTitle: (json['option_title'] ?? '').toString(),
      votes: json['votes'] is int ? json['votes'] : int.tryParse('${json['votes']}') ?? 0,
      percentage: (json['percentage'] ?? '').toString(),
    );
  }
}

class PollInteractionSummaryModel {
  final int votes;
  final int comments;
  final int reactions;
  final int reports;
  final int bookmarks;

  PollInteractionSummaryModel({
    required this.votes,
    required this.comments,
    required this.reactions,
    required this.reports,
    required this.bookmarks,
  });

  factory PollInteractionSummaryModel.fromJson(Map<String, dynamic> json) {
    return PollInteractionSummaryModel(
      votes: json['votes'] is int ? json['votes'] : int.tryParse('${json['votes']}') ?? 0,
      comments: json['comments'] is int ? json['comments'] : int.tryParse('${json['comments']}') ?? 0,
      reactions: json['reactions'] is int ? json['reactions'] : int.tryParse('${json['reactions']}') ?? 0,
      reports: json['reports'] is int ? json['reports'] : int.tryParse('${json['reports']}') ?? 0,
      bookmarks: json['bookmarks'] is int ? json['bookmarks'] : int.tryParse('${json['bookmarks']}') ?? 0,
    );
  }
}

class PollInsightsModel {
  final int pollId;
  final String title;
  final List<PollInsightBreakdownModel> votesBreakdown;
  final PollInteractionSummaryModel interactionSummary;
  final String createdAt;
  final String? endDate;

  PollInsightsModel({
    required this.pollId,
    required this.title,
    required this.votesBreakdown,
    required this.interactionSummary,
    required this.createdAt,
    required this.endDate,
  });

  factory PollInsightsModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>;

    return PollInsightsModel(
      pollId: data['poll_id'] is int ? data['poll_id'] : int.tryParse('${data['poll_id']}') ?? 0,
      title: (data['title'] ?? '').toString(),
      votesBreakdown: (data['votes_breakdown'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(PollInsightBreakdownModel.fromJson)
          .toList(),
      interactionSummary: PollInteractionSummaryModel.fromJson(
        (data['interaction_summary'] as Map?)?.cast<String, dynamic>() ?? {},
      ),
      createdAt: (data['created_at'] ?? '').toString(),
      endDate: data['end_date']?.toString(),
    );
  }
}