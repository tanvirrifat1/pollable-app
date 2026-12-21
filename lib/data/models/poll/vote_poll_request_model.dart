class VotePollRequestModel {
  final String optionId;
  final bool isAnonymous;

  VotePollRequestModel({
    required this.optionId,
    required this.isAnonymous,
  });

  Map<String, dynamic> toJson() {
    return {
      'option_id': optionId,
      'is_anonymous': isAnonymous,
    };
  }
}