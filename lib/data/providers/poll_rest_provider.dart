import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';
import '../models/poll/add_comment_request_model.dart';
import '../models/poll/create_poll_request_model.dart';
import '../models/poll/report_poll_request_model.dart';
import '../models/poll/vote_poll_request_model.dart';

class PollRestProvider extends GetConnect {
  final SecureStorageService secureStorageService;

  PollRestProvider({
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

  Future<Response<dynamic>> votePoll({
    required int pollId,
    required VotePollRequestModel request,
  }) async {
    return post(
      ApiConstants.pollVote(pollId),
      request.toJson(),
      headers: await _authHeaders(),
    );
  }

  Future<Response<dynamic>> reactPoll({
    required int pollId,
  }) async {
    return post(
      ApiConstants.pollReact(pollId),
      {},
      headers: await _authHeaders(),
    );
  }

  Future<Response<dynamic>> bookmarkPoll({
    required int pollId,
  }) async {
    return post(
      ApiConstants.pollBookmark(pollId),
      {},
      headers: await _authHeaders(),
    );
  }

  Future<Response<dynamic>> getComments({
    required int pollId,
  }) async {
    return get(
      ApiConstants.pollComment(pollId),
      headers: await _authHeaders(isJson: false),
    );
  }

  Future<Response<dynamic>> addComment({
    required int pollId,
    required AddCommentRequestModel request,
  }) async {
    return post(
      ApiConstants.pollComment(pollId),
      request.toJson(),
      headers: await _authHeaders(),
    );
  }

  Future<Response<dynamic>> reportPoll({
    required int pollId,
    required ReportPollRequestModel request,
  }) async {
    return post(
      ApiConstants.pollReport(pollId),
      request.toJson(),
      headers: await _authHeaders(),
    );
  }


  /// Create Poll

  Future<Response<dynamic>> createPoll({
    required Map<String, dynamic> payload,
  }) async {
    return post(
      ApiConstants.createPoll,
      payload,
      headers: await _authHeaders(),
    );
  }

  Future<Response<dynamic>> getPollTopics() async {
    return get(
      ApiConstants.pollTopics,
      headers: await _authHeaders(isJson: false),
    );
  }

  Future<Response<dynamic>> searchUsers({
    required String search,
    int page = 1,
    int pageSize = 20,
  }) async {
    return get(
      ApiConstants.usersSearch(
        search: Uri.encodeQueryComponent(search),
        page: page,
        pageSize: pageSize,
      ),
      headers: await _authHeaders(),
    );
  }

  Future<Response<dynamic>> getPollInsights({
    required int pollId,
  }) async {
    return get(
      ApiConstants.pollInsights(pollId),
      headers: await _authHeaders(isJson: false),
    );
  }
}