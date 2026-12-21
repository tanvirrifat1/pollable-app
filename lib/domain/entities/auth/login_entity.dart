class LoginEntity {
  final bool success;
  final String message;
  final String accessToken;
  final String refreshToken;

  LoginEntity({
    required this.success,
    required this.message,
    required this.accessToken,
    required this.refreshToken,
  });
}