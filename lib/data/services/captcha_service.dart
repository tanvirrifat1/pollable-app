import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../config/api_constants.dart';

/// Invisible anti-bot check sent with sign-up and password-reset requests.
///
/// The backend hands out a signed proof-of-work challenge: find n in
/// [0, maxnumber] with sha256(salt + n) == challenge. A phone solves it in a
/// fraction of a second; a script creating thousands of accounts pays that cost
/// for every one. The answer goes to the backend as `altcha`, which checks its
/// signature, expiry and that it is used only once.
class CaptchaService extends GetConnect {
  /// The `altcha` value to send, or null if no challenge could be fetched or
  /// solved; the request is then sent without it and the backend decides.
  Future<String?> payload() async {
    try {
      final response = await get('${ApiConstants.baseUrl}/accounts/captcha/')
          .timeout(const Duration(seconds: 10));
      final body = response.body;
      if (!response.isOk || body is! Map) return null;
      final data = body['data'];
      if (data is! Map || data['algorithm'] != 'SHA-256') return null;
      final challenge = Map<String, dynamic>.from(data);

      // Off the UI thread, so the button spinner keeps animating.
      final number = await compute(solveCaptchaChallenge, challenge);
      if (number == null) return null;

      return base64Encode(utf8.encode(jsonEncode({
        'algorithm': challenge['algorithm'],
        'challenge': challenge['challenge'],
        'number': number,
        'salt': challenge['salt'],
        'signature': challenge['signature'],
      })));
    } catch (_) {
      return null;
    }
  }
}

/// Brute-forces the challenge; public only so it can be unit tested.
@visibleForTesting
int? solveCaptchaChallenge(Map<String, dynamic> challenge) {
  final salt = challenge['salt'] as String;
  final target = challenge['challenge'] as String;
  final max = (challenge['maxnumber'] as num).toInt();
  for (var n = 0; n <= max; n++) {
    if (sha256.convert(utf8.encode('$salt$n')).toString() == target) return n;
  }
  return null;
}
