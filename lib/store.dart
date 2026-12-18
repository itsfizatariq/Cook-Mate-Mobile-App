import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show ThemeMode;

import 'crypto_utils.dart';
import 'models.dart';
import 'seed_data.dart';
import 'shopping.dart';
import 'storage.dart';

part 'store_feedback.dart';
part 'store_auth.dart';
part 'store_recipes.dart';
part 'store_shopping.dart';

Map<String, dynamic> asJsonMap(dynamic value) {
  if (value is Map) return value.map((k, v) => MapEntry('$k', v));
  return <String, dynamic>{};
}

List<dynamic> asJsonList(dynamic value) => value is List ? value : <dynamic>[];

int asInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? fallback;
}

double asDouble(dynamic value, [double fallback = 0]) {
  if (value is num) return value.toDouble();
  return double.tryParse('$value') ?? fallback;
}

Map<String, int> asIntMap(dynamic value) {
  final out = <String, int>{};
  for (final entry in asJsonMap(value).entries) {
    if (entry.value is num) out[entry.key] = (entry.value as num).toInt();
  }
  return out;
}

List<String> restorePosition(
  List<String> list,
  String id,
  List<String> previous,
) {
  if (list.contains(id)) return list;
  final i = previous.indexOf(id);
  String? following;
  for (var n = i + 1; n < previous.length; n++) {
    if (list.contains(previous[n])) {
      following = previous[n];
      break;
    }
  }
  String? preceding;
  for (var n = i - 1; n >= 0; n--) {
    if (list.contains(previous[n])) {
      preceding = previous[n];
      break;
    }
  }
  final int at;
  if (following != null) {
    at = list.indexOf(following);
  } else if (preceding != null) {
    at = list.indexOf(preceding) + 1;
  } else {
    at = i < list.length ? (i < 0 ? 0 : i) : list.length;
  }
  final next = List<String>.from(list);
  next.insert(at.clamp(0, next.length), id);
  return next;
}

class AuthResult {
  const AuthResult({this.fieldErrors = const {}, this.formError});
  final Map<String, String> fieldErrors;
  final String? formError;
  bool get ok => formError == null && fieldErrors.isEmpty;
}

class UndoOffer {
  UndoOffer({
    required this.id,
    required this.message,
    required this.ownerId,
    required this.restore,
  });

  final int id;
  final String message;
  final String? ownerId;
  final String? Function() restore;
  Duration remaining = const Duration(seconds: 15);
  DateTime? startedAt;
  Timer? timer;
  bool hovered = false;
  bool focused = false;
  bool done = false;
}

class ShoppingSnapshot {
  const ShoppingSnapshot({
    required this.items,
    required this.marks,
    required this.review,
    required this.checked,
  });

  final Map<String, ShoppingItem> items;
  final Map<String, Mark> marks;
  final bool review;
  final Map<String, bool> checked;
}

class _OtherRef {
  _OtherRef({
    required this.key,
    required this.before,
    required this.slots,
    required this.savedVersion,
    required this.planVersions,
  });

  final String key;
  final List<String> before;
  final List<String> slots;
  final int? savedVersion;
  final Map<String, int> planVersions;
}

class AppStore extends ChangeNotifier {
  AppStore(this._kv, {this.pbkdf2Iterations = 210000}) {
    _migrate();
  }

  final KeyValueStore _kv;
  final int pbkdf2Iterations;

  // Feedback state.
  final List<UndoOffer> _undoOffers = <UndoOffer>[];
  int _undoSeq = 0;
  String? _toast;
  bool _toastError = false;
  Timer? _toastTimer;
  String? _pendingFlash;

  String? get toastMessage => _toast;
  bool get toastError => _toastError;
  List<UndoOffer> get undoOffers => List<UndoOffer>.unmodifiable(_undoOffers);

  // Appearance preference. This is app-wide and survives account switches.
  ThemeMode get themeMode {
    switch (rawGet('themeMode', 'system')) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  void setThemeMode(ThemeMode mode) {
    if (mode == themeMode) return;
    rawPut(
      'themeMode',
      mode == ThemeMode.light
          ? 'light'
          : (mode == ThemeMode.dark ? 'dark' : 'system'),
    );
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Raw storage helpers. Every key carries the same cookmate: prefix as
  // the web prototype.
  // ---------------------------------------------------------------------

  dynamic rawGet(String key, dynamic fallback) {
    final raw = _kv.read('cookmate:$key');
    if (raw == null) return fallback;
    try {
      final decoded = jsonDecode(raw);
      return decoded ?? fallback;
    } catch (_) {
      return fallback;
    }
  }

  void rawPut(String key, dynamic value) {
    _kv.write('cookmate:$key', jsonEncode(value));
  }

  void rawRemove(String key) => _kv.remove('cookmate:$key');

  String _scopedKey(String id, String key) => 'scope:$id:$key';

  dynamic readScope(String id, String key, dynamic fallback) =>
      rawGet(_scopedKey(id, key), fallback);

  void writeScope(String id, String key, dynamic value) =>
      rawPut(_scopedKey(id, key), value);

  bool _personal(String key) =>
      const ['saved', 'plan', 'checked', 'shopping', 'profile'].contains(key) ||
      key.startsWith('undoVersions:');

  dynamic get(String key, dynamic fallback) => _personal(key)
      ? readScope(scopeId, key, fallback)
      : rawGet(key, fallback);

  void put(String key, dynamic value) =>
      _personal(key) ? writeScope(scopeId, key, value) : rawPut(key, value);

  // ---------------------------------------------------------------------
  // Accounts and profile.
  // ---------------------------------------------------------------------

  List<Account> get accounts => asJsonList(
    rawGet('accounts', []),
  ).whereType<Map>().map((e) => Account.fromJson(asJsonMap(e))).toList();

  void _writeAccounts(List<Account> list) =>
      rawPut('accounts', list.map((a) => a.toJson()).toList());

  Map<String, dynamic>? get _rawUser {
    final value = rawGet('user', null);
    return value is Map ? asJsonMap(value) : null;
  }

  String? get userId {
    final u = _rawUser;
    return u == null ? null : '${u['id']}';
  }

  String get scopeId => userId ?? 'guest';

  Map<String, dynamic>? get user {
    final u = _rawUser;
    if (u == null) return null;
    final profile = readScope('${u['id']}', 'profile', {});
    return {...u, ...asJsonMap(profile)};
  }

  String get userDisplayName {
    final u = user;
    if (u == null) return '';
    return '${u['name'] ?? ''}';
  }

  void _migrate() {
    var accountList = accounts
        .map(
          (a) => a.id.isEmpty
              ? Account(
                  id: generateId(),
                  name: a.name,
                  email: a.email,
                  salt: a.salt,
                  hash: a.hash,
                )
              : a,
        )
        .toList();
    _writeAccounts(accountList);
    final oldValue = rawGet('user', null);
    final old = oldValue is Map ? asJsonMap(oldValue) : null;
    Account? active;
    if (old != null) {
      for (final a in accountList) {
        if (a.id == old['id'] || a.email == old['email']) {
          active = a;
          break;
        }
      }
      rawPut(
        'user',
        active == null
            ? null
            : {
                'id': active.id,
                'email': active.email,
                'name': old['name'] ?? active.name,
              },
      );
    }
    for (final a in accountList) {
      if (readScope(a.id, 'profile', null) == null) {
        writeScope(a.id, 'profile', {
          'name': a.id == active?.id ? (old?['name'] ?? a.name) : a.name,
          'email': a.email,
        });
      }
    }
    if (rawGet('migration:scopes:v1', false) == true) return;
    final id = scopeId;
    final defaults = <String, dynamic>{
      'saved': <dynamic>[],
      'plan': <String, dynamic>{},
      'checked': <String, dynamic>{},
      'shopping': <String, dynamic>{},
      'undoVersions:saved': <String, dynamic>{},
      'undoVersions:plan': <String, dynamic>{},
      'undoVersions:checked': <String, dynamic>{},
    };
    for (final entry in defaults.entries) {
      final k = entry.key;
      final oldValue = rawGet(k, entry.value);
      final existing = readScope(id, k, entry.value);
      if (k == 'saved') {
        final merged = <String>{
          ...asJsonList(oldValue).map((e) => '$e'),
          ...asJsonList(existing).map((e) => '$e'),
        }.toList();
        writeScope(id, k, merged);
      } else {
        writeScope(id, k, {...asJsonMap(oldValue), ...asJsonMap(existing)});
      }
    }
    final customMapped = asJsonList(rawGet('custom', [])).whereType<Map>().map((
      raw,
    ) {
      final r = asJsonMap(raw);
      for (final a in accountList) {
        if (a.email == r['owner']) return {...r, 'owner': a.id};
      }
      return r;
    }).toList();
    rawPut('custom', customMapped);
    rawPut('migration:scopes:v1', true);
    for (final k in defaults.keys) {
      rawRemove(k);
    }
  }

  Map<String, String> _stringMap(dynamic value) => {
    for (final e in asJsonMap(value).entries)
      if (e.value != null) e.key: '${e.value}',
  };

  void notifyChange() => notifyListeners();

  @override
  void dispose() {
    _toastTimer?.cancel();
    for (final offer in _undoOffers) {
      offer.done = true;
      offer.timer?.cancel();
    }
    _undoOffers.clear();
    super.dispose();
  }
}
