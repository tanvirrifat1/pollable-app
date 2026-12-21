import 'dart:convert';
import 'dart:io';

import 'package:davebarzz/data/services/captcha_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('solves a backend-issued challenge', () {
    final path = Platform.environment['CAPTCHA_CHALLENGES'];
    if (path == null) return; // cross-language check only runs when a challenge file is given
    final challenge = (jsonDecode(File(path).readAsStringSync()) as List)[1] as Map<String, dynamic>;
    final sw = Stopwatch()..start();
    final number = solveCaptchaChallenge(challenge);
    expect(number, isNotNull);
    File('$path.dart_out').writeAsStringSync(base64Encode(utf8.encode(jsonEncode({
      'algorithm': challenge['algorithm'], 'challenge': challenge['challenge'], 'number': number,
      'salt': challenge['salt'], 'signature': challenge['signature'],
    }))));
    // ignore: avoid_print
    print('dart solve ms=${sw.elapsedMilliseconds}');
  });

  test('returns null when no number matches', () {
    expect(solveCaptchaChallenge({'salt': 'x', 'challenge': 'nope', 'maxnumber': 10}), isNull);
  });
}
