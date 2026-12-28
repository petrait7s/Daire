import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class SecurityService {
  final secureStorage = const FlutterSecureStorage();
  final localAuth = LocalAuthentication();

  Future<bool> hasPin() async => (await secureStorage.read(key: 'app_pin_hash')) != null;

  Future<void> setPin(String pin) async {
    final digest = sha256.convert(utf8.encode(pin)).toString();
    await secureStorage.write(key: 'app_pin_hash', value: digest);
    await secureStorage.write(key: 'app_lock_enabled', value: 'true');
  }

  Future<bool> verifyPin(String pin) async {
    final expected = await secureStorage.read(key: 'app_pin_hash');
    return expected != null && expected == sha256.convert(utf8.encode(pin)).toString();
  }

  Future<bool> biometricAvailable() async {
    try {
      return await localAuth.canCheckBiometrics || await localAuth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateBiometric() async {
    try {
      return await localAuth.authenticate(
        localizedReason: 'Unlock your private diary',
        options: const AuthenticationOptions(biometricOnly: false, stickyAuth: true),
      );
    } catch (_) {
      return false;
    }
  }

}

