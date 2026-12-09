import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

/// Face ID / Touch ID / fingerprint via the OS. Only iOS and Android are
/// supported; elsewhere [isAvailable] is false and the lock stays off.
class LockService {
  final _auth = LocalAuthentication();

  bool get _platformSupported =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.iOS || defaultTargetPlatform == TargetPlatform.android);

  Future<bool> isAvailable() async {
    if (!_platformSupported) return false;
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  /// Shows the system prompt. Falls back to the device passcode.
  Future<bool> authenticate(String reason) async {
    if (!_platformSupported) return true;
    try {
      return await _auth.authenticate(localizedReason: reason, persistAcrossBackgrounding: true);
    } catch (_) {
      return false;
    }
  }
}

final lockServiceProvider = Provider<LockService>((ref) => LockService());
