import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

final class AppLogger {
  AppLogger({Logger? logger})
    : _logger =
          logger ??
          Logger(
            level: kDebugMode ? Level.debug : Level.warning,
            printer: PrettyPrinter(methodCount: 0, noBoxingByDefault: true),
          );

  final Logger _logger;

  static final _secretPatterns = <RegExp>[
    RegExp(r'(Bearer\s+)[A-Za-z0-9._-]+', caseSensitive: false),
    RegExp(
      r'("?(?:password|token|refreshToken|accessToken|secret)"?\s*[:=]\s*"?)[^",\s}]+',
      caseSensitive: false,
    ),
  ];

  static String redact(String input) {
    var output = input;
    for (final pattern in _secretPatterns) {
      output = output.replaceAllMapped(pattern, (match) {
        final prefix = match.group(1) ?? '';
        return '$prefix[REDACTED]';
      });
    }
    return output;
  }

  void debug(String message) => _logger.d(redact(message));
  void info(String message) => _logger.i(redact(message));
  void warn(String message) => _logger.w(redact(message));
  void error(String message, [Object? err, StackTrace? stack]) =>
      _logger.e(redact(message), error: err, stackTrace: stack);
}
