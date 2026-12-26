enum TelemetryKind { screen, event, error, breadcrumb }

final class TelemetryRecord {
  const TelemetryRecord({
    required this.kind,
    required this.name,
    required this.timestamp,
    this.attributes = const <String, Object?>{},
  });

  final TelemetryKind kind;
  final String name;
  final DateTime timestamp;
  final Map<String, Object?> attributes;
}

abstract interface class CrashReporter {
  void recordError(Object error, StackTrace? stack, {String? context});
  void addBreadcrumb(String message, {Map<String, Object?>? data});
  void setUserId(String? userId);
}

abstract interface class AnalyticsTracker {
  void trackScreen(String screenName);
  void trackEvent(String name, {Map<String, Object?>? properties});
}

final class TelemetryBuffer {
  TelemetryBuffer({this.maxSize = 50});

  final int maxSize;
  final List<TelemetryRecord> _records = <TelemetryRecord>[];

  List<TelemetryRecord> get records =>
      List<TelemetryRecord>.unmodifiable(_records);

  void push(TelemetryRecord record) {
    _records.add(record);
    if (_records.length > maxSize) {
      _records.removeAt(0);
    }
  }

  void clear() => _records.clear();
}

final class DefaultTelemetryService implements CrashReporter, AnalyticsTracker {
  DefaultTelemetryService({TelemetryBuffer? buffer})
    : buffer = buffer ?? TelemetryBuffer();

  final TelemetryBuffer buffer;
  String? _userId;

  String? get userId => _userId;

  @override
  void recordError(Object error, StackTrace? stack, {String? context}) {
    buffer.push(
      TelemetryRecord(
        kind: TelemetryKind.error,
        name: context ?? error.runtimeType.toString(),
        timestamp: DateTime.now().toUtc(),
        attributes: <String, Object?>{
          'error': error.toString(),
          'hasStack': stack != null,
          if (_userId != null) 'userId': _userId,
        },
      ),
    );
  }

  @override
  void addBreadcrumb(String message, {Map<String, Object?>? data}) {
    buffer.push(
      TelemetryRecord(
        kind: TelemetryKind.breadcrumb,
        name: message,
        timestamp: DateTime.now().toUtc(),
        attributes: data ?? const <String, Object?>{},
      ),
    );
  }

  @override
  void setUserId(String? userId) {
    _userId = userId;
    addBreadcrumb(userId == null ? 'user_cleared' : 'user_identified');
  }

  @override
  void trackScreen(String screenName) {
    buffer.push(
      TelemetryRecord(
        kind: TelemetryKind.screen,
        name: screenName,
        timestamp: DateTime.now().toUtc(),
      ),
    );
  }

  @override
  void trackEvent(String name, {Map<String, Object?>? properties}) {
    buffer.push(
      TelemetryRecord(
        kind: TelemetryKind.event,
        name: name,
        timestamp: DateTime.now().toUtc(),
        attributes: properties ?? const <String, Object?>{},
      ),
    );
  }
}
