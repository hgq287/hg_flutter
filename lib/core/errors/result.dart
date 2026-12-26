import 'package:hg_flutter/core/errors/app_error.dart';

final class AppResult<T> {
  const AppResult._({this._value, this._error});

  factory AppResult.ok(T value) => AppResult._(value: value);
  factory AppResult.err(AppError error) => AppResult._(error: error);

  final T? _value;
  final AppError? _error;

  bool get isSuccess => _error == null;
  bool get isError => _error != null;

  T get value => _value as T;
  AppError get error => _error!;

  R fold<R>(R Function(AppError error) onError, R Function(T value) onSuccess) {
    if (_error != null) {
      return onError(_error);
    }
    return onSuccess(_value as T);
  }
}
