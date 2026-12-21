import 'dart:io';

import 'package:davebarzz/config/api_constants.dart';

/// Tells the backend a poll was shared, so "Shares" in Poll Insights counts it.
/// Fire-and-forget: a failure here must never block sharing.
class PollShareTracker {
  PollShareTracker._();

  static Future<void> record(int pollId) async {
    if (pollId <= 0) return;
    final client = HttpClient();
    try {
      final request = await client
          .postUrl(Uri.parse('${ApiConstants.baseUrl}/polls/$pollId/share/'));
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      request.contentLength = 0;
      final response = await request.close();
      await response.drain<void>();
    } catch (_) {
      // Counting shares is best effort.
    } finally {
      client.close(force: true);
    }
  }
}
