class OtpRequestModel {
  final String action;
  final String phone;
  final String? otp;

  OtpRequestModel({
    required this.action,
    required this.phone,
    this.otp,
  });

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{
      'action': action,
      'phone': phone,
    };

    if (otp != null && otp!.isNotEmpty) {
      map['otp'] = otp;
    }

    return map;
  }
}