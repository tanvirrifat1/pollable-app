import 'dart:io';

class UpdateProfileRequestModel {
  final String? dateOfBirth;
  final String? gender;
  final String? ethnicity;
  final String? biodata;
  final String? email;
  final List<int>? topics;
  final File? image;

  UpdateProfileRequestModel({
    this.dateOfBirth,
    this.gender,
    this.ethnicity,
    this.biodata,
    this.email,
    this.topics,
    this.image,
  });

  Map<String, String> toFields() {
    final Map<String, String> fields = {};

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
    if (email != null && email!.isNotEmpty) {
      fields['email'] = email!;
    }
    if (topics != null && topics!.isNotEmpty) {
      fields['topics'] = topics.toString();
    }

    return fields;
  }
}