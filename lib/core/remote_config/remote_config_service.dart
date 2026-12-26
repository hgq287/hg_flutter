import 'package:hg_flutter/core/http/api_client.dart';
import 'package:hg_flutter/core/remote_config/semver.dart';

enum AppGateKind { none, forceUpdate, maintenance }

final class RemoteConfig {
  const RemoteConfig({
    this.minVersion = '1.0.0',
    this.maintenance = false,
    this.maintenanceMessage,
    this.storeUrl,
    this.flags = const <String, bool>{},
  });

  final String minVersion;
  final bool maintenance;
  final String? maintenanceMessage;
  final String? storeUrl;
  final Map<String, bool> flags;
}

final class AppGateDecision {
  const AppGateDecision({
    required this.kind,
    this.message,
    this.storeUrl,
    this.isSimulated = false,
  });

  static const none = AppGateDecision(kind: AppGateKind.none);

  final AppGateKind kind;
  final String? message;
  final String? storeUrl;
  final bool isSimulated;
}

final class RemoteConfigService {
  const RemoteConfigService(this._client);

  final ApiClient _client;

  Future<RemoteConfig> fetch({bool? maintenance, String? minVersion}) async {
    final query = <String, dynamic>{
      if (maintenance != null) 'maintenance': maintenance.toString(),
      if (minVersion != null && minVersion.isNotEmpty) 'minVersion': minVersion,
    };
    final data = await _client.get(
      '/v1/app/config',
      queryParameters: query.isEmpty ? null : query,
      requiresAuth: false,
    );

    final rawFlags = data['flags'];
    final flags = <String, bool>{};
    if (rawFlags is Map) {
      for (final entry in rawFlags.entries) {
        if (entry.value is bool) {
          flags[entry.key.toString()] = entry.value as bool;
        }
      }
    }

    return RemoteConfig(
      minVersion: data['minVersion']?.toString() ?? '1.0.0',
      maintenance: data['maintenance'] == true,
      maintenanceMessage: data['maintenanceMessage']?.toString(),
      storeUrl: data['storeUrl']?.toString(),
      flags: flags,
    );
  }

  AppGateDecision evaluate({
    required RemoteConfig config,
    required String currentVersion,
  }) {
    if (config.maintenance) {
      return AppGateDecision(
        kind: AppGateKind.maintenance,
        message: config.maintenanceMessage,
      );
    }
    if (isVersionBelow(currentVersion, config.minVersion)) {
      return AppGateDecision(
        kind: AppGateKind.forceUpdate,
        storeUrl: config.storeUrl,
      );
    }
    return AppGateDecision.none;
  }
}
