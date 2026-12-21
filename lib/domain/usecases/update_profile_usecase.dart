import 'dart:io';

import '../../data/models/profile/profile_response_model.dart';
import '../repositories/profile_repository.dart';

class UpdateProfileParams {
  final String email;
  final String dateOfBirth;
  final String gender;
  final String ethnicity;
  final String biodata;
  final File? image;

  UpdateProfileParams({
    required this.email,
    required this.dateOfBirth,
    required this.gender,
    required this.ethnicity,
    required this.biodata,
    this.image,
  });
}

class UpdateProfileUseCase {
  final ProfileRepository repository;

  UpdateProfileUseCase({required this.repository});

  Future<ProfileDataModel> call(UpdateProfileParams params) async {
    return await repository.updateProfile(
      email: params.email,
      dateOfBirth: params.dateOfBirth,
      gender: params.gender,
      ethnicity: params.ethnicity,
      biodata: params.biodata,
      image: params.image,
    );
  }
}