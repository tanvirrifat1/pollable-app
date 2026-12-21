class UpdateInterestsRequestModel {
  final List<int> topics;

  UpdateInterestsRequestModel({
    required this.topics,
  });

  Map<String, dynamic> toJson() {
    return {
      'topics': topics,
    };
  }
}