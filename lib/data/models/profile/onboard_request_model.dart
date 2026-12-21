import 'dart:io';

class OnboardRequestModel {
  final String? dateOfBirth;
  final String? gender;
  final String? ethnicity;
  final String? biodata;
  final List<int>? topics;
  final File? image;

  OnboardRequestModel({
    this.dateOfBirth,
    this.gender,
    this.ethnicity,
    this.biodata,
    this.topics,
    this.image,
  });

  Map<String, String> toFields() {
    final fields = <String, String>{};

    if (dateOfBirth != null && dateOfBirth!.isNotEmpty) {
      fields['date_of_birth'] = dateOfBirth!;
    }

    if (gender != null && gender!.isNotEmpty) {
      fields['gender'] = gender!;
    }

    if (ethnicity != null && ethnicity!.isNotEmpty) {
      fields['ethnicity'] = ethnicity!;
    }

    if (biodata != null && biodata!.isNotEmpty) {
      fields['biodata'] = biodata!;
    }

    if (topics != null && topics!.isNotEmpty) {
      fields['topics'] = topics.toString();
    }

    return fields;
  }
}