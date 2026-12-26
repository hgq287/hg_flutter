import 'package:local_auth/local_auth.dart';
import 'package:hg_flutter/core/settings/settings_repository.dart';

final class BiometricAvailability {
  const BiometricAvailability({required this.available, required this.label});

  final bool available;
  final String label;
}

abstract interface class BiometricAuthAdapter {
  Future<BiometricAvailability> checkAvailability();
  Future<bool> authenticate(String reason);
}

final class LocalAuthBiometricAdapter implements BiometricAuthAdapter {
  LocalAuthBiometricAdapter({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<BiometricAvailability> checkAvailability() async {
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      if (!supported || !canCheck) {
        return const BiometricAvailability(
          available: false,
          label: 'Biometrics',
        );
      }
      final types = await _auth.getAvailableBiometrics();
      if (types.contains(BiometricType.face)) {
        return const BiometricAvailability(available: true, label: 'Face ID');
      }
      if (types.contains(BiometricType.fingerprint)) {
        return const BiometricAvailability(available: true, label: 'Touch ID');
      }
      return const BiometricAvailability(available: true, label: 'Biometrics');
    } catch (_) {
      return const BiometricAvailability(available: false, label: 'Biometrics');
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(localizedReason: reason);
    } catch (_) {
      return false;
    }
  }
}

final class FakeBiometricAuthAdapter implements BiometricAuthAdapter {
  FakeBiometricAuthAdapter({
    this.available = true,
    this.label = 'Face ID',
    this.shouldSucceed = true,
  });

  bool available;
  String label;
  bool shouldSucceed;

  @override
  Future<BiometricAvailability> checkAvailability() async =>
      BiometricAvailability(available: available, label: label);

  @override
  Future<bool> authenticate(String reason) async => shouldSucceed;
}

final class BiometricLockService {
  const BiometricLockService({required this._adapter, required this._settings});

  final BiometricAuthAdapter _adapter;
  final SettingsRepository _settings;

  bool get isEnabled => _settings.isBiometricLockEnabled();

  Future<BiometricAvailability> checkAvailability() =>
      _adapter.checkAvailability();

  Future<bool> setEnabled(bool enabled, {required String promptReason}) async {
    if (!enabled) {
      await _settings.setBiometricLockEnabled(false);
      return true;
    }
    final availability = await _adapter.checkAvailability();
    if (!availability.available) {
      return false;
    }
    final verified = await _adapter.authenticate(promptReason);
    if (verified) {
      await _settings.setBiometricLockEnabled(true);
    }
    return verified;
  }

  Future<bool> unlock(String promptReason) =>
      _adapter.authenticate(promptReason);
}
