class ResetPasswordResponseModel {
  final bool success;
  final String message;
  final dynamic data;

  ResetPasswordResponseModel({
    required this.success,
    required this.message,
    required this.data,
  });

  factory ResetPasswordResponseModel.fromJson(Map<String, dynamic> json) {
    return ResetPasswordResponseModel(
      success: json['success'] == true,
      message: json['message']?.toString() ?? '',
      data: json['data'],
    );
  }

  int? get resetSecret {
    if (data is Map && data['reset_secret'] != null) {
      return int.tryParse(data['reset_secret'].toString());
    }
    return null;
  }
}