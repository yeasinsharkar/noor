import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

/// App-lock PIN handling.
///
/// The PIN itself is never stored. We store a random salt and an
/// iterated SHA-256 hash (10,000 rounds) in the local state document
/// (SharedPreferences). This is a casual privacy lock, not bank-grade
/// security: someone with full device/file access could brute-force a
/// short PIN offline. flutter_secure_storage/local_auth were not added
/// in v0.3.0 (see docs/ROADMAP.md); the hash+salt design keeps the PIN
/// out of plaintext and out of data exports.

const pinIterations = 10000;

String newPinSalt() {
  final r = Random.secure();
  return base64Encode(List<int>.generate(16, (_) => r.nextInt(256)));
}

String hashPin(String pin, String salt) {
  var digest = sha256.convert(utf8.encode('$salt:$pin')).bytes;
  for (var i = 1; i < pinIterations; i++) {
    digest = sha256.convert([...digest, ...utf8.encode(salt)]).bytes;
  }
  return base64Encode(digest);
}

bool verifyPin(String pin, String? salt, String? expectedHash) {
  if (salt == null || expectedHash == null) return false;
  final actual = hashPin(pin, salt);
  // Constant-time-ish comparison.
  if (actual.length != expectedHash.length) return false;
  var diff = 0;
  for (var i = 0; i < actual.length; i++) {
    diff |= actual.codeUnitAt(i) ^ expectedHash.codeUnitAt(i);
  }
  return diff == 0;
}

bool isValidPin(String pin) =>
    pin.length >= 4 && pin.length <= 8 && RegExp(r'^\d+$').hasMatch(pin);

/// Which PIN hash the current session has unlocked. Set after a
/// correct PIN entry or right after setting/changing the PIN (so the
/// user is not locked out immediately). Cleared when the app has been
/// in the background for a while (see app.dart).
final unlockedPinHash = ValueNotifier<String?>(null);
