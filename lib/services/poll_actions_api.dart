import 'dart:convert';
import 'dart:io';

import '../config/api_constants.dart';
import 'app_snackbar.dart';
import 'http_json_body.dart';
import 'secure_storage_service.dart';

/// Poll actions from the poll options menu that every feed screen shares.
///
/// Failures are shown to the user here (with the server's message), so
/// callers only need to handle success.
class PollActionsApi {
  PollActionsApi._();

  static final SecureStorageService _storage = SecureStorageService();

  /// `POST /polls/{id}/report/` with the reason the user picked.
  static Future<bool> reportPoll({
    required int pollId,
    required String reason,
  }) {
    return _send(
      'POST',
      '/polls/$pollId/report/',
      {'reason': reason},
      fallbackError: 'Could not report this poll.',
    );
  }

  /// `PATCH /polls/{id}/vote/`: make the user's existing vote anonymous or not.
  static Future<bool> setVoteAnonymous({
    required int pollId,
    required bool isAnonymous,
  }) {
    return _send(
      'PATCH',
      '/polls/$pollId/vote/',
      {'is_anonymous': isAnonymous},
      fallbackError: 'Could not update your vote.',
    );
  }

  static Future<bool> _send(
    String method,
    String path,
    Map<String, dynamic> body, {
    required String fallbackError,
  }) async {
    final client = HttpClient();
    try {
      final token = await _storage.getAccessToken();
      if (token == null || token.trim().isEmpty) {
        AppSnackbar.show('Error', 'Please log in first.');
        return false;
      }

      final request =
          await client.openUrl(method, Uri.parse('${ApiConstants.baseUrl}$path'));
      request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      writeJsonBody(request, jsonEncode(body));

      final response = await request.close();
      final text = await response.transform(utf8.decoder).join();

      Map<String, dynamic>? decoded;
      try {
        final value = jsonDecode(text);
        if (value is Map<String, dynamic>) decoded = value;
      } catch (_) {}

      final ok = response.statusCode >= 200 &&
          response.statusCode < 300 &&
          decoded?['success'] != false;
      if (!ok) {
        final message = decoded?['message']?.toString();
        AppSnackbar.show(
          'Error',
          message == null || message.isEmpty ? fallbackError : message,
        );
      }
      return ok;
    } catch (_) {
      AppSnackbar.show('Error', fallbackError);
      return false;
    } finally {
      client.close(force: true);
    }
  }
}
