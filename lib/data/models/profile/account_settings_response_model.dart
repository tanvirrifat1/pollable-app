class AccountSettingsResponseModel {
  final bool notificationOn;

  const AccountSettingsResponseModel({
    required this.notificationOn,
  });

  factory AccountSettingsResponseModel.fromJson(Map<String, dynamic> json) {
    return AccountSettingsResponseModel(
      notificationOn: json['data']?['notification_on'] == true,
    );
  }
}