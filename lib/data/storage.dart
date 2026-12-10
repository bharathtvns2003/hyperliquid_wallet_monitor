import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Thin JSON wrapper over SharedPreferences (localStorage on web,
/// NSUserDefaults / SharedPreferences on mobile).
///
/// Key layout (all values JSON):
/// ```
///   session.profile             -> active profile id
///   p.{profile}.rule.{address}  -> AlertRule
///   p.{profile}.ckpt.{address}  -> AlertCheckpoint
///   p.{profile}.inbox           -> bounded list of AlertItem
/// ```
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
  static const String sessionKey = 'session.profile';

  String? getString(String key) => _prefs.getString(key);

  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);

  Future<void> remove(String key) => _prefs.remove(key);

  /// Returns null (rather than throwing) for missing or corrupted values.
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
