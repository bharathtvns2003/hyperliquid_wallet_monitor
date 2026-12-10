import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

// SharedPreferences. Keys:
//   session.profile
//   session.lastPath
//   p.{profile}.rule.{address}
//   p.{profile}.ckpt.{address}
//   p.{profile}.inbox
//   p.{profile}.filters.{address}
class AppStorage {
  AppStorage(this._prefs);

  final SharedPreferences _prefs;

  static Future<AppStorage> open() async =>
      AppStorage(await SharedPreferences.getInstance());

  static String ruleKey(String profile, String address) =>
      'p.$profile.rule.$address';
  static String checkpointKey(String profile, String address) =>
      'p.$profile.ckpt.$address';
  static String inboxKey(String profile) => 'p.$profile.inbox';
  static String filtersKey(String profile, String address) =>
      'p.$profile.filters.$address';
  static const String sessionKey = 'session.profile';
  static const String lastPathKey = 'session.lastPath';

  String? getString(String key) => _prefs.getString(key);

  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);

  Future<void> remove(String key) => _prefs.remove(key);

  Object? readJson(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> writeJson(String key, Object? value) =>
      _prefs.setString(key, jsonEncode(value));
}
