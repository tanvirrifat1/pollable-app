class AdModel {
  final int id;
  final String title;
  final String description;
  final String file;
  final String linkUrl;
  final String companyName;
  final String companyWebsite;
  final String companyEmail;
  final String companyLogo;
  final String companyLogoUrl;
  final String adsType;
  final bool isActive;
  final int responseCount;
  final String startDate;
  final String endDate;
  final String createdAt;

  const AdModel({
    required this.id,
    required this.title,
    required this.description,
    required this.file,
    required this.linkUrl,
    required this.companyName,
    required this.companyWebsite,
    required this.companyEmail,
    required this.companyLogo,
    required this.companyLogoUrl,
    required this.adsType,
    required this.isActive,
    required this.responseCount,
    required this.startDate,
    required this.endDate,
    required this.createdAt,
  });

  factory AdModel.fromJson(Map<String, dynamic> json) {
    return AdModel(
      id: _toInt(json['id']),
      title: (json['title'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      file: (json['file'] ?? '').toString(),
      linkUrl: (json['link_url'] ?? '').toString(),
      companyName: (json['company_name'] ?? '').toString(),
      companyWebsite: (json['company_website'] ?? '').toString(),
      companyEmail: (json['company_email'] ?? '').toString(),
      companyLogo: (json['company_logo'] ?? '').toString(),
      companyLogoUrl: (json['company_logo_url'] ?? '').toString(),
      adsType: (json['ads_type'] ?? '').toString(),
      isActive: json['is_active'] == true,
      responseCount: _toInt(json['response_count']),
      startDate: (json['start_date'] ?? '').toString(),
      endDate: (json['end_date'] ?? '').toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }

  bool get isVideo => adsType.toLowerCase() == 'video';

  bool get isBanner => adsType.toLowerCase() == 'banner';

  static int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }
}