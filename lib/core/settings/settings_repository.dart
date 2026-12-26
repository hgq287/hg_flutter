import 'package:hg_flutter/core/storage/storage.dart';

enum AppearanceMode { system, light, dark }

enum AppLocale { en, vi }

final class SettingsKeys {
  static const appearance = 'settings.appearance';
  static const locale = 'settings.locale';
  static const onboardingDone = 'settings.onboardingDone';
  static const lastEmail = 'settings.lastEmail';
  static const apiUrlOverride = 'settings.apiUrlOverride';
  static const biometricLockEnabled = 'settings.biometricLockEnabled';
}

final class SettingsRepository {
  const SettingsRepository(this._kv);

  final KeyValueStorage _kv;

  AppearanceMode getAppearance() {
    final raw = _kv.getString(SettingsKeys.appearance);
    return switch (raw) {
      'light' => AppearanceMode.light,
      'dark' => AppearanceMode.dark,
      _ => AppearanceMode.system,
    };
  }

  Future<void> setAppearance(AppearanceMode mode) =>
      _kv.setString(SettingsKeys.appearance, mode.name);

  AppLocale getLocale() {
    final raw = _kv.getString(SettingsKeys.locale);
    return raw == 'vi' ? AppLocale.vi : AppLocale.en;
  }

  Future<void> setLocale(AppLocale locale) =>
      _kv.setString(SettingsKeys.locale, locale.name);

  bool isOnboardingDone() => _kv.getBool(SettingsKeys.onboardingDone) ?? false;

  Future<void> setOnboardingDone(bool done) =>
      _kv.setBool(SettingsKeys.onboardingDone, done);

  String? getLastEmail() => _kv.getString(SettingsKeys.lastEmail);

  Future<void> setLastEmail(String email) =>
      _kv.setString(SettingsKeys.lastEmail, email);

  String? getApiUrlOverride() => _kv.getString(SettingsKeys.apiUrlOverride);

  Future<void> setApiUrlOverride(String? url) {
    final trimmed = url?.trim() ?? '';
    if (trimmed.isEmpty) {
      return _kv.remove(SettingsKeys.apiUrlOverride);
    }
    return _kv.setString(SettingsKeys.apiUrlOverride, trimmed);
  }

  bool isBiometricLockEnabled() =>
      _kv.getBool(SettingsKeys.biometricLockEnabled) ?? false;

  Future<void> setBiometricLockEnabled(bool enabled) =>
      _kv.setBool(SettingsKeys.biometricLockEnabled, enabled);

  List<String> allKeys() => _kv.keys();

  String? rawPreview(String key) {
    final str = _kv.getString(key);
    if (str != null) {
      return str;
    }
    final b = _kv.getBool(key);
    if (b != null) {
      return b.toString();
    }
    return null;
  }
}
