import 'dart:convert';
import 'dart:io';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';
import '../models/profile/my_poll_model.dart';
import '../models/profile/onboard_request_model.dart';
import '../models/profile/update_interests_request_model.dart';

class ProfileProvider extends GetConnect {
  final SecureStorageService secureStorageService;

  ProfileProvider({
    required this.secureStorageService,
  });

  Future<Map<String, String>> _authHeaders({
    bool isJson = true,
  }) async {
    final token = await secureStorageService.getAccessToken();

    final headers = <String, String>{
      'Authorization': 'Bearer $token',
    };

    if (isJson) {
      headers['Content-Type'] = 'application/json';
    }

    return headers;
  }

  Future<Response<dynamic>> getTopics() async {
    return get(
      ApiConstants.topics,
      headers: await _authHeaders(isJson: false),
    );
  }

  /// Topic ids the signed-in user has already picked.
  Future<List<int>> getMyInterestTopicIds() async {
    final response = await get(
      '${ApiConstants.profileInterests}?action=my_interests',
      headers: await _authHeaders(isJson: false),
    );
    final body = response.body;
    final data = body is Map ? body['data'] : null;
    final interests = data is Map ? data['interests'] : null;
    if (response.statusCode != 200 || interests is! List) {
      throw 'Failed to load your interests';
    }
    return interests
        .whereType<Map>()
        .map((e) => int.tryParse('${e['topic_id']}'))
        .whereType<int>()
        .toList();
  }

  Future<Response<dynamic>> updateInterests(
      UpdateInterestsRequestModel request,
      ) async {
    return put(
      ApiConstants.profileInterests,
      request.toJson(),
      headers: await _authHeaders(),
    );
  }

  Future<Response<dynamic>> onboard(
      OnboardRequestModel request,
      ) async {
    final token = await secureStorageService.getAccessToken();

    final uri = Uri.parse(ApiConstants.onboard);
    final multipartRequest = http.MultipartRequest('POST', uri);

    multipartRequest.headers['Authorization'] = 'Bearer $token';

    multipartRequest.fields.addAll(request.toFields());

    if (request.image != null) {
      multipartRequest.files.add(
        await http.MultipartFile.fromPath(
          'image',
          request.image!.path,
        ),
      );
    }

    final streamedResponse = await multipartRequest.send();
    final response = await http.Response.fromStream(streamedResponse);

    dynamic decodedBody;
    try {
      decodedBody = jsonDecode(response.body);
    } catch (_) {
      decodedBody = response.body;
    }

    return Response(
      statusCode: response.statusCode,
      body: decodedBody,
      bodyString: response.body,
    );
  }

  Future<Response<dynamic>> getProfile() async {
    return get(
      ApiConstants.profile,
      headers: await _authHeaders(isJson: false),
    );
  }

  Future<Response<dynamic>> updateProfile({
    required String email,
    required String dateOfBirth,
    required String gender,
    required String ethnicity,
    required String biodata,
    File? image,
  }) async {
    final token = await secureStorageService.getAccessToken();

    final uri = Uri.parse(ApiConstants.profile);
    final multipartRequest = http.MultipartRequest('PUT', uri);

    multipartRequest.headers['Authorization'] = 'Bearer $token';

    multipartRequest.fields['email'] = email;
    multipartRequest.fields['date_of_birth'] = dateOfBirth;
    multipartRequest.fields['gender'] = gender.toLowerCase();
    multipartRequest.fields['ethnicity'] = ethnicity.toLowerCase();
    multipartRequest.fields['biodata'] = biodata;

    if (image != null) {
      multipartRequest.files.add(
        await http.MultipartFile.fromPath(
          'image',
          image.path,
        ),
      );
    }

    final streamedResponse = await multipartRequest.send();
    final response = await http.Response.fromStream(streamedResponse);

    dynamic decodedBody;
    try {
      decodedBody = jsonDecode(response.body);
    } catch (_) {
      decodedBody = response.body;
    }

    return Response(
      statusCode: response.statusCode,
      body: decodedBody,
      bodyString: response.body,
    );
  }

  Future<Response<dynamic>> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    return post(
      ApiConstants.password,
      {
        'action': 'change_password',
        'old_password': oldPassword,
        'new_password': newPassword,
      },
      headers: await _authHeaders(),
    );
  }

  Future<Response<dynamic>> deleteProfile({
    required String password,
    String? reason,
  }) async {
    // GetConnect.delete() can't carry a body; the backend needs the password.
    return request(
      ApiConstants.profile,
      'DELETE',
      body: {
        'password': password,
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
      headers: await _authHeaders(),
    );
  }

  Future<dynamic> getTermsConditions() async {
    final response = await get('${ApiConstants.baseUrl}/pages/terms-conditions/');
    return response.body;
  }

  Future<dynamic> getPrivacyPolicy() async {
    final response = await get('${ApiConstants.baseUrl}/pages/privacy-policy/');
    return response.body;
  }

  Future<List<MyPollModel>> getMyPolls() async {
    final token = await secureStorageService.getAccessToken();

    final response = await http.get(
      Uri.parse('${ApiConstants.baseUrl}/polls/?action=my_polls'),
      headers: {
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      },
    );

    final decoded = jsonDecode(response.body);

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final List data = (decoded['data'] as List?) ?? [];
      return data
          .whereType<Map<String, dynamic>>()
          .map(MyPollModel.fromJson)
          .toList();
    }

    throw Exception(
      (decoded is Map<String, dynamic> ? decoded['message'] : null)?.toString() ??
          'Failed to fetch my polls',
    );
  }

  Future<Map<String, dynamic>> updateAccountPrivacy({
    required bool isPrivate,
  }) async {
    final token = await secureStorageService.getAccessToken();

    final request = http.MultipartRequest(
      'PUT',
      Uri.parse('${ApiConstants.baseUrl}/accounts/profile/update-privacy/'),
    );

    request.headers.addAll({
      'Authorization': 'Bearer $token',
      'Accept': 'application/json',
    });

    request.fields['private_mode'] = isPrivate ? 'private' : 'public';

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    final body = jsonDecode(response.body);

    if (response.statusCode == 200 || response.statusCode == 201) {
      return body;
    } else {
      throw Exception(body['message'] ?? 'Failed to update privacy');
    }
  }

  Future<Map<String, dynamic>> getAccountSettings() async {
    final token = await secureStorageService.getAccessToken();

    final response = await http.get(
      Uri.parse('${ApiConstants.baseUrl}/accounts/settings/'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    final body = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return body;
    } else {
      throw Exception(body['message'] ?? 'Failed to fetch settings');
    }
  }

  Future<Map<String, dynamic>> updateNotificationSettings({
    required bool notificationOn,
  }) async {
    final token = await secureStorageService.getAccessToken();

    final response = await http.put(
      Uri.parse('${ApiConstants.baseUrl}/accounts/settings/'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'notification_on': notificationOn,
      }),
    );

    final body = jsonDecode(response.body);

    if (response.statusCode == 200) {
      return body;
    } else {
      throw Exception(body['message'] ?? 'Failed to update settings');
    }
  }
}