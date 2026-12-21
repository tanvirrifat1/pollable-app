class RegisterResponseModel {
  final bool success;
  final String message;
  final RegisterUserDataModel data;

  RegisterResponseModel({
    required this.success,
    required this.message,
    required this.data,
  });

  factory RegisterResponseModel.fromJson(Map<String, dynamic> json) {
    return RegisterResponseModel(
      success: json['success'] == true,
      message: (json['message'] ?? '').toString(),
      data: RegisterUserDataModel.fromJson(
        json['data'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}

class RegisterUserDataModel {
  final String username;
  final String name;
  final String phone;
  final String email;

  RegisterUserDataModel({
    required this.username,
    required this.name,
    required this.phone,
    required this.email,
  });

  factory RegisterUserDataModel.fromJson(Map<String, dynamic> json) {
    return RegisterUserDataModel(
      username: (json['username'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      phone: (json['phone'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
    );
  }
}