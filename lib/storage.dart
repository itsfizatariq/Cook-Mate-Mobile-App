import 'package:shared_preferences/shared_preferences.dart';

/// Synchronous key-value storage with the same read/write shape as localStorage.
abstract class KeyValueStore {
  String? read(String key);
  void write(String key, String value);
  void remove(String key);
}

class PrefsStore extends KeyValueStore {
  PrefsStore(SharedPreferences prefs) : _prefs = prefs {
    for (final key in prefs.getKeys()) {
      final value = prefs.get(key);
      if (value is String) _cache[key] = value;
    }
  }

  final SharedPreferences _prefs;
  final Map<String, String> _cache = <String, String>{};

  @override
  String? read(String key) => _cache[key];

  @override
  void write(String key, String value) {
    _cache[key] = value;
    _prefs.setString(key, value);
  }

  @override
  void remove(String key) {
    _cache.remove(key);
    _prefs.remove(key);
  }
}

/// In-memory store used by tests and for previews.
class MemoryStore extends KeyValueStore {
  MemoryStore([Map<String, String>? seed]) : _data = {...?seed};

  final Map<String, String> _data;
  bool throwOnWrite = false;
  int? maxValueLength;

  @override
  String? read(String key) => _data[key];

  @override
  void write(String key, String value) {
    if (throwOnWrite) throw StateError('Storage unavailable');
    if (maxValueLength != null && value.length > maxValueLength!) {
      throw StateError('Storage full');
    }
    _data[key] = value;
  }

  @override
  void remove(String key) => _data.remove(key);

  Map<String, String> snapshot() => Map<String, String>.unmodifiable(_data);
}
