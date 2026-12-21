import 'dart:convert';
import 'dart:io';

import 'package:davebarzz/config/api_constants.dart';
import 'package:davebarzz/services/secure_storage_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// App theme. The choice is kept on the device (so the right theme shows
/// before login) and, for a logged-in user, in the backend's
/// `/accounts/settings/` `theme` field ("light" / "dark"), so it follows the
/// account to other devices.
class ThemeManager extends ChangeNotifier {
  static ThemeManager? _instance;

  ThemeManager._();

  factory ThemeManager.getInstance() {
    _instance ??= ThemeManager._();
    return _instance!;
  }

  static const _storage = FlutterSecureStorage();
  static const _localKey = 'theme_mode';

  ThemeMode _themeMode = ThemeMode.light;
  ThemeMode get themeMode => _themeMode;

  // Bumped on every local change, so a slow server read started earlier
  // can't overwrite what the user just picked.
  int _changeCounter = 0;

  /// Restores the theme saved on this device. Call before runApp.
  Future<void> loadLocal() async {
    try {
      final saved = await _storage.read(key: _localKey);
      if (saved == 'dark' || saved == 'light') {
        _themeMode = _fromName(saved!);
      }
    } catch (_) {
      // Unreadable storage: keep the light default.
    }
  }

  void toggleTheme() {
    setThemeMode(_themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
  }

  void setThemeMode(ThemeMode mode) {
    if (mode == _themeMode) return;
    _changeCounter++;
    _themeMode = mode;
    notifyListeners();
    _saveLocal();
    _pushToServer();
  }

  /// Applies the logged-in user's saved theme from the backend.
  Future<void> syncFromServer() async {
    final startedAt = _changeCounter;
    final body = await _request('GET');
    final theme = (body?['data'] as Map?)?['theme'];
    if (theme != 'dark' && theme != 'light') return;
    if (startedAt != _changeCounter) return; // user changed it meanwhile
    final mode = _fromName(theme as String);
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    _saveLocal();
  }

  Future<void> _saveLocal() async {
    try {
      await _storage.write(key: _localKey, value: _name(_themeMode));
    } catch (_) {}
  }

  Future<void> _pushToServer() async {
    await _request('PUT', {'theme': _name(_themeMode)});
  }

  /// Calls /accounts/settings/ when logged in; returns the decoded body or
  /// null (not logged in, offline, error).
  Future<Map<String, dynamic>?> _request(String method, [Map<String, dynamic>? payload]) async {
    final token = await SecureStorageService().getAccessToken();
    if (token == null || token.trim().isEmpty) return null;

    final client = HttpClient();
    try {
      final request = await client.openUrl(
        method,
        Uri.parse('${ApiConstants.baseUrl}/accounts/settings/'),
      );
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (payload != null) {
        // Daphne ignores chunked bodies, so send a fixed Content-Length.
        final bytes = utf8.encode(jsonEncode(payload));
        request.headers.contentType = ContentType.json;
        request.contentLength = bytes.length;
        request.add(bytes);
      }
      final response = await request.close();
      final text = await response.transform(utf8.decoder).join();
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(text);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }

  static ThemeMode _fromName(String name) =>
      name == 'dark' ? ThemeMode.dark : ThemeMode.light;

  static String _name(ThemeMode mode) =>
      mode == ThemeMode.dark ? 'dark' : 'light';
}
