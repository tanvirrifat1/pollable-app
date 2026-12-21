import '../../../domain/entities/auth/login_entity.dart';

class LoginResponseModel extends LoginEntity {
  LoginResponseModel({
    required super.success,
    required super.message,
    required super.accessToken,
    required super.refreshToken,
  });

  factory LoginResponseModel.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? {};

    return LoginResponseModel(
      success: json['success'] == true,
      message: (json['message'] ?? '').toString(),
      accessToken: (data['access'] ?? '').toString(),
      refreshToken: (data['refresh'] ?? '').toString(),
    );
  }
}