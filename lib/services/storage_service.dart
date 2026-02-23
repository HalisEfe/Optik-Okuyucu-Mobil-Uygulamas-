import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class StorageKeys {
  static const String answerKey = 'answer_key_v1';
  static const String results = 'results_v1';
  static const String answerKeysList = 'answer_keys_list_v1';
}

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();

  Future<void> saveJson(String key, Map<String, Object?> value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(value));
  }

  Future<Map<String, Object?>?> readJson(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final str = prefs.getString(key);
    if (str == null) return null;
    final obj = jsonDecode(str);
    if (obj is Map<String, Object?>) return obj;
    return null;
  }

  Future<void> saveStringList(String key, List<String> value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(key, value);
  }

  Future<List<String>> readStringList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(key) ?? <String>[];
  }
}


