class PollInsightsEntity {
  final int pollId;
  final String title;
  final List<PollInsightOptionEntity> votesBreakdown;
  final PollInteractionSummaryEntity interactionSummary;
  final DateTime? createdAt;
  final String? endDate;

  const PollInsightsEntity({
    required this.pollId,
    required this.title,
    required this.votesBreakdown,
    required this.interactionSummary,
    required this.createdAt,
    required this.endDate,
  });
}

class PollInsightOptionEntity {
  final int optionId;
  final String optionTitle;
  final int votes;
  final String percentage;

  const PollInsightOptionEntity({
    required this.optionId,
    required this.optionTitle,
    required this.votes,
    required this.percentage,
  });
}

class PollInteractionSummaryEntity {
  final int votes;
  final int comments;
  final int reactions;
  final int reports;
  final int bookmarks;
  final int shares;

  const PollInteractionSummaryEntity({
    required this.votes,
    required this.comments,
    required this.reactions,
    required this.reports,
    required this.bookmarks,
    this.shares = 0,
  });
}