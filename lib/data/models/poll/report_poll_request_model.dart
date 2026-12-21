class ReportPollRequestModel {
  final String reason;

  ReportPollRequestModel({
    required this.reason,
  });

  Map<String, dynamic> toJson() {
    return {
      'reason': reason,
    };
  }
}