import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

String generateId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

String _hex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

/// PBKDF2-HMAC-SHA-256, one 32 byte block, matching the web prototype.
String pbkdf2Sha256(String password, String salt, int iterations) {
  final hmac = Hmac(sha256, utf8.encode(password));
  final block = <int>[...utf8.encode(salt), 0, 0, 0, 1];
  var u = hmac.convert(block).bytes;
  final result = List<int>.from(u);
  for (var i = 1; i < iterations; i++) {
    u = hmac.convert(u).bytes;
    for (var j = 0; j < result.length; j++) {
      result[j] ^= u[j];
    }
  }
  return _hex(result);
}

String derivePasswordHash(List<String> args) =>
    pbkdf2Sha256(args[0], args[1], int.parse(args[2]));

String legacyPasswordHash(String email, String password) =>
    _hex(sha256.convert(utf8.encode('$email|$password')).bytes);
