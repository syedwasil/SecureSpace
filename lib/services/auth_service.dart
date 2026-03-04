import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:camera/camera.dart';
import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class AuthService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  static const String _pinKey = 'vault_pin_hash';
  static const String _fakePinKey = 'vault_fake_pin_hash';
  static const String _encKeyKey = 'vault_enc_key';
  static const String _isSetupKey = 'vault_is_setup';
  static const String _biometricKey = 'vault_biometric_enabled';
  static const String _autoLockKey = 'vault_auto_lock';
  static const String _intruderKey = 'vault_intruder_selfie';
  static const String _failedAttemptsKey = 'vault_failed_attempts';

  final LocalAuthentication _localAuth = LocalAuthentication();

  static String _hashPin(String pin) {
    final bytes = utf8.encode('securespace_salt_$pin');
    return sha256.convert(bytes).toString();
  }

  Future<bool> isFirstLaunch() async {
    final value = await _storage.read(key: _isSetupKey);
    return value == null;
  }

  Future<void> setupPin(String pin) async {
    await _storage.write(key: _pinKey, value: _hashPin(pin));
    await _storage.write(key: _isSetupKey, value: 'true');
    // Generate and store encryption key on first setup
    final existingKey = await _storage.read(key: _encKeyKey);
    if (existingKey == null) {
      final key = _generateEncryptionKey();
      await _storage.write(key: _encKeyKey, value: key);
    }
  }

  Future<bool> verifyPin(String pin) async {
    final stored = await _storage.read(key: _pinKey);
    return stored == _hashPin(pin);
  }

  Future<void> setupFakePin(String pin) async {
    await _storage.write(key: _fakePinKey, value: _hashPin(pin));
  }

  Future<bool> hasFakePin() async {
    final value = await _storage.read(key: _fakePinKey);
    return value != null && value.isNotEmpty;
  }

  Future<bool> isFakePinLogin(String pin) async {
    final stored = await _storage.read(key: _fakePinKey);
    if (stored == null) return false;
    return stored == _hashPin(pin);
  }

  Future<bool> changePin(String oldPin, String newPin) async {
    if (await verifyPin(oldPin)) {
      await setupPin(newPin);
      return true;
    }
    return false;
  }

  Future<String?> getEncryptionKey() async {
    return await _storage.read(key: _encKeyKey);
  }

  Future<bool> isBiometricEnabled() async {
    final value = await _storage.read(key: _biometricKey);
    return value == 'true';
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    await _storage.write(key: _biometricKey, value: enabled ? 'true' : 'false');
  }

  Future<bool> canUseBiometrics() async {
    try {
      final isAvailable = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();
      return isAvailable && isDeviceSupported;
    } catch (e) {
      return false;
    }
  }

  Future<bool> authenticateBiometric() async {
    try {
      return await _localAuth.authenticate(
        localizedReason: 'Authenticate to access SecureSpace',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
    } catch (e) {
      return false;
    }
  }

  Future<int> getFailedAttempts() async {
    final value = await _storage.read(key: _failedAttemptsKey);
    return int.tryParse(value ?? '0') ?? 0;
  }

  Future<void> incrementFailedAttempts() async {
    final current = await getFailedAttempts();
    await _storage.write(
      key: _failedAttemptsKey,
      value: (current + 1).toString(),
    );
  }

  Future<void> resetFailedAttempts() async {
    await _storage.write(key: _failedAttemptsKey, value: '0');
  }

  Future<int> getAutoLockMinutes() async {
    final value = await _storage.read(key: _autoLockKey);
    return int.tryParse(value ?? '5') ?? 5;
  }

  Future<void> setAutoLockMinutes(int minutes) async {
    await _storage.write(key: _autoLockKey, value: minutes.toString());
  }

  Future<bool> isIntruderSelfieEnabled() async {
    final value = await _storage.read(key: _intruderKey);
    return value == 'true';
  }

  Future<void> setIntruderSelfieEnabled(bool enabled) async {
    await _storage.write(key: _intruderKey, value: enabled ? 'true' : 'false');
  }

  // ---- INTRUDER SELFIE ----

  Future<void> captureIntruderSelfie(XFile photo) async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final intruderDir = Directory('${appDir.path}/.intruders');
      if (!await intruderDir.exists()) {
        await intruderDir.create(recursive: true);
      }

      final fileName = 'intruder_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final savedPath = p.join(intruderDir.path, fileName);
      await File(photo.path).copy(savedPath);
    } catch (e) {
      // Silent fail
    }
  }

  Future<List<String>> getIntruderSelfies() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final intruderDir = Directory('${appDir.path}/.intruders');
      if (!await intruderDir.exists()) return [];

      return intruderDir
          .listSync()
          .whereType<File>()
          .map((f) => f.path)
          .toList()
        ..sort((a, b) => b.compareTo(a)); // Newest first
    } catch (_) {
      return [];
    }
  }

  Future<void> deleteIntruderSelfie(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }

  String _generateEncryptionKey() {
    // 32 bytes = 256-bit key represented as hex
    final now = DateTime.now().millisecondsSinceEpoch;
    final salt = 'securespace_v1_$now';
    return sha256.convert(utf8.encode(salt)).toString();
  }
}
