import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:get/get.dart';

import '../../config/api_constants.dart';
import '../../services/secure_storage_service.dart';
import '../models/create_poll/draft_poll_response_model.dart';

class CreatePollProvider extends GetConnect {
  final SecureStorageService secureStorageService;

  CreatePollProvider({
    required this.secureStorageService,
  });

  WebSocket? _draftSocket;
  StreamSubscription? _draftSubscription;

  Future<Map<String, String>> _headers() async {
    final token = await secureStorageService.getAccessToken();

    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      // 'Accept': 'application/json',
    };
  }

  Future<dynamic> getTopics() async {
    final response = await get(
      '${ApiConstants.baseUrl}/polls/topics/',
      headers: await _headers(),
    );
    return response.body;
  }

  Future<dynamic> getUsers({
    required String search,
    int page = 1,
    int pageSize = 20,
  }) async {
    final encodedSearch = Uri.encodeQueryComponent(search);

    final response = await get(
      '${ApiConstants.baseUrl}/accounts/users/?search=$encodedSearch&page=$page&page_size=$pageSize',
      headers: await _headers(),
    );
    return response.body;
  }

  Future<dynamic> getPollInsights({
    required int pollId,
  }) async {
    final response = await get(
      '${ApiConstants.baseUrl}/polls/$pollId/insights/',
      headers: await _headers(),
    );
    return response.body;
  }

  Future<dynamic> createPoll({
    required String title,
    required int duration,
    required bool allowComment,
    required String privacy,
    required bool isAnonymous,
    required bool isDraft,
    required List<Map<String, dynamic>> options,
    required List<int> topics,
    required List<String> tags,
    String? image,
  }) async {
    final body = {
      "title": title,
      "duration": duration,
      "allow_comment": allowComment,
      "privacy": privacy,
      "is_anonymous": isAnonymous,
      "is_draft": isDraft,
      "options": options,
      "topics": topics,
      "tags": tags,
      "image": image,
    };
    print("----------------------------------------${jsonEncode(body)}");
    print('------------------------------------${ApiConstants.baseUrl}/polls/');

    final response = await post(
      '${ApiConstants.baseUrl}/polls/',
      jsonEncode(body),
      headers: await _headers(),
    );
    print("----------------${response.body}");
    print(response.statusCode);

    return response.body;
  }

  Future<bool> createTag({
    required int pollId,
    List<int>? userIds,
  }) async {
    try {
      if (userIds == null) {
        return false;
      }
      if (userIds.isEmpty) {
        return false;
      }
      final body = {
        "user_ids": userIds,
      };

      final response = await post(
        '${ApiConstants.baseUrl}/polls/$pollId/tag-people/',
        jsonEncode(body),
        headers: await _headers(),
      );

      if (response.statusCode! >= 200 && response.statusCode! < 300) {
        return true;
      } else {
        return false;
      }
    } catch(e) {
      print(e);
      return false;
    }
  }



  Future<dynamic> getSharedPollDetails({
    required int pollId,
  }) async {
    final response = await get(
      '${ApiConstants.baseUrl}/polls/share/details/$pollId/',
      headers: await _headers(),
    );
    return response.body;
  }



  Future<List<DraftPollResponseModel>> getMyDrafts({
    int limit = 20,
    int offset = 0,
  }) async {
    final completer = Completer<List<DraftPollResponseModel>>();

    try {
      final token = await secureStorageService.getAccessToken();

      if (token == null || token.isEmpty) {
        throw Exception('Token not found');
      }

      await disconnectDraftSocket();

      final uri = Uri.parse(
        '${ApiConstants.baseWsUrl}/ws/polls/?token=$token',
      );

      _draftSocket = await WebSocket.connect(uri.toString());

      _draftSubscription = _draftSocket!.listen(
            (event) {
          try {
            final Map<String, dynamic> jsonData = jsonDecode(event as String);
            final String type = jsonData['type']?.toString() ?? '';

            if (type == 'connection_established') {
              final message = jsonEncode({
                "action": "get_my_drafts",
                "limit": limit,
                "offset": offset,
              });

              _draftSocket?.add(message);
              return;
            }

            if (type == 'my_drafts') {
              final data = jsonData['data'] as Map<String, dynamic>? ?? {};
              final polls = (data['polls'] as List?) ?? [];

              final result = polls
                  .whereType<Map<String, dynamic>>()
                  .map(DraftPollResponseModel.fromJson)
                  .toList();

              if (!completer.isCompleted) {
                completer.complete(result);
              }
            }
          } catch (e) {
            if (!completer.isCompleted) {
              completer.completeError(e);
            }
          }
        },
        onError: (error) {
          if (!completer.isCompleted) {
            completer.completeError(error);
          }
        },
        onDone: () {
          if (!completer.isCompleted) {
            completer.complete(<DraftPollResponseModel>[]);
          }
        },
        cancelOnError: true,
      );

      return await completer.future.timeout(
        const Duration(seconds: 15),
      );
    } catch (e) {
      rethrow;
    }
  }



  Future<dynamic> updatePoll({
    required int pollId,
    required String title,
    required int duration,
    required bool allowComment,
    required String privacy,
    required bool isAnonymous,
    required bool isDraft,
    required List<Map<String, dynamic>> options,
    required List<int> topics,
    required List<String> tags,
    List<int>? taggedPeople,
    String? image,
  }) async {
    final body = {
      "poll_id": pollId,
      "title": title,
      "duration": duration,
      "allow_comment": allowComment,
      "privacy": privacy,
      "is_anonymous": isAnonymous,
      "is_draft": isDraft,
      "options": options,
      "topics": topics,
      "tags": tags,
      "tagged_people": taggedPeople ?? [],
      "image": image,
    };

    print(body);
    print('${ApiConstants.baseUrl}/polls/');

    final response = await put(
      '${ApiConstants.baseUrl}/polls/',
      jsonEncode(body),
      headers: await _headers(),
    );

    print(response.statusCode);
    print(response.body);

    return response.body;
  }



  /// Publishes a draft as-is: only flips is_draft, so the server keeps its
  /// options, images and topics (PUT is a partial update).
  Future<bool> publishDraft({
    required int pollId,
  }) async {
    final response = await put(
      '${ApiConstants.baseUrl}/polls/',
      jsonEncode({"poll_id": pollId, "is_draft": false}),
      headers: await _headers(),
    );
    final body = response.body;
    return response.statusCode == 200 &&
        (body is! Map || body['success'] != false);
  }

  Future<bool> deletePoll({
    required int pollId,
  }) async {
    final body = {
      "poll_id": pollId,
    };

    print(body);
    print('${ApiConstants.baseUrl}/polls/');

    final response = await request(
      '${ApiConstants.baseUrl}/polls/',
      'DELETE',
      body: jsonEncode(body),
      headers: await _headers(),
    );

    print(response.statusCode);
    print(response.body);

    return response.statusCode == 204;
  }



  Future<void> disconnectDraftSocket() async {
    await _draftSubscription?.cancel();
    await _draftSocket?.close();
    _draftSubscription = null;
    _draftSocket = null;
  }
}