import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class LocalStore {
  LocalStore(this._preferences);

  final SharedPreferences _preferences;

  static Future<LocalStore> create() async {
    final preferences = await SharedPreferences.getInstance();
    return LocalStore(preferences);
  }

  List<Map<String, dynamic>> readJsonList(String key) {
    final raw = _preferences.getStringList(key) ?? <String>[];
    return raw
        .map((entry) => jsonDecode(entry) as Map<String, dynamic>)
        .toList(growable: false);
  }

  Map<String, dynamic>? readJsonMap(String key) {
    final raw = _preferences.getString(key);
    if (raw == null) {
      return null;
    }
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  String? readString(String key) {
    return _preferences.getString(key);
  }

  Future<void> writeJsonList(String key, List<Map<String, dynamic>> value) {
    final encoded = value.map(jsonEncode).toList(growable: false);
    return _preferences.setStringList(key, encoded);
  }

  Future<void> writeJsonMap(String key, Map<String, dynamic> value) {
    return _preferences.setString(key, jsonEncode(value));
  }

  Future<void> writeString(String key, String value) {
    return _preferences.setString(key, value);
  }
}
