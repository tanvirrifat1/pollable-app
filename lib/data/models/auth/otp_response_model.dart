class OtpResponseModel {
  final bool success;
  final String message;
  final String accessToken;
  final String refreshToken;

  OtpResponseModel({
    required this.success,
    required this.message,
    required this.accessToken,
    required this.refreshToken,
  });

  factory OtpResponseModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? {};

    return OtpResponseModel(
      success: json['success'] == true,
      message: (json['message'] ?? '').toString(),
      accessToken: (data['access'] ?? '').toString(),
      refreshToken: (data['refresh'] ?? '').toString(),
    );
  }
}