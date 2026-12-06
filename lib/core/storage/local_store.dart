import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tiny synchronous JSON store for the data that has to survive an app
/// restart: likes, saves, tags, feed folders, settings and watch history.
///
/// Values are cached in memory so notifiers can read them during `build()`
/// without an async loading state. Call [init] once from `main()`.
class LocalStore {
  LocalStore._();

  static final LocalStore instance = LocalStore._();

  static const String _prefix = 'my_reels.';

  SharedPreferences? _prefs;
  final Map<String, Object?> _memory = <String, Object?>{};

  /// Loads SharedPreferences. When the plugin is unavailable (widget tests,
  /// desktop previews) the store silently keeps everything in memory.
  Future<void> init() async {
    if (_prefs != null) return;
    try {
      _prefs = await SharedPreferences.getInstance();
    } catch (error) {
      debugPrint('LocalStore: running without persistence ($error)');
    }
  }

  Object? read(String key) {
    final memoryValue = _memory[key];
    if (memoryValue != null) return memoryValue;
    final prefs = _prefs;
    if (prefs == null) return null;
    final raw = prefs.getString('$_prefix$key');
    if (raw == null) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  List<String> readStringList(String key) {
    final value = read(key);
    if (value is List) {
      return [
        for (final item in value)
          if (item is String) item,
      ];
    }
    return const <String>[];
  }

  Set<String> readStringSet(String key) => readStringList(key).toSet();

  Map<String, String> readStringMap(String key) {
    final value = read(key);
    if (value is Map) {
      return {
        for (final entry in value.entries)
          if (entry.key is String && entry.value is String)
            entry.key as String: entry.value as String,
      };
    }
    return const <String, String>{};
  }

  Map<String, List<String>> readStringListMap(String key) {
    final value = read(key);
    if (value is Map) {
      return {
        for (final entry in value.entries)
          if (entry.key is String && entry.value is List)
            entry.key as String: [
              for (final item in entry.value as List)
                if (item is String) item,
            ],
      };
    }
    return const <String, List<String>>{};
  }

  Map<String, int> readIntMap(String key) {
    final value = read(key);
    if (value is Map) {
      return {
        for (final entry in value.entries)
          if (entry.key is String && entry.value is num)
            entry.key as String: (entry.value as num).toInt(),
      };
    }
    return const <String, int>{};
  }

  String? readString(String key) {
    final value = read(key);
    return value is String ? value : null;
  }

  bool readBool(String key, {bool fallback = false}) {
    final value = read(key);
    return value is bool ? value : fallback;
  }

  int readInt(String key, {int fallback = 0}) {
    final value = read(key);
    return value is num ? value.toInt() : fallback;
  }

  double readDouble(String key, {double fallback = 0}) {
    final value = read(key);
    return value is num ? value.toDouble() : fallback;
  }

  /// Stores [value] as JSON. Passing null removes the value.
  void write(String key, Object? value) {
    if (value == null) {
      _memory.remove(key);
    } else {
      _memory[key] = value;
    }
    final prefs = _prefs;
    if (prefs == null) return;
    final storageKey = '$_prefix$key';
    if (value == null) {
      prefs.remove(storageKey);
    } else {
      prefs.setString(storageKey, jsonEncode(value));
    }
  }

  /// Forgets every value written by My Reels.
  void clear() {
    _memory.clear();
    final prefs = _prefs;
    if (prefs == null) return;
    final keys = prefs.getKeys().where((key) => key.startsWith(_prefix)).toList();
    for (final key in keys) {
      prefs.remove(key);
    }
  }
}
