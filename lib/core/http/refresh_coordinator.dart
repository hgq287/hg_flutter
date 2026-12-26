import 'package:hg_flutter/core/http/token_store.dart';

typedef RefreshCallback = Future<TokenPair?> Function(String refreshToken);

final class RefreshCoordinator {
  RefreshCoordinator({
    required this._tokenStore,
    required this._onRefresh,
    this.onSessionExpired,
  });

  final TokenStore _tokenStore;
  final RefreshCallback _onRefresh;
  final Future<void> Function()? onSessionExpired;

  Future<TokenPair?>? _inFlight;

  Future<TokenPair?> refresh() {
    final existing = _inFlight;
    if (existing != null) {
      return existing;
    }

    final future = _execute();
    _inFlight = future;
    future.whenComplete(() {
      if (identical(_inFlight, future)) {
        _inFlight = null;
      }
    });
    return future;
  }

  Future<TokenPair?> _execute() async {
    final current = await _tokenStore.read();
    if (current == null) {
      await onSessionExpired?.call();
      return null;
    }
    try {
      final next = await _onRefresh(current.refreshToken);
      if (next == null) {
        await _tokenStore.clear();
        await onSessionExpired?.call();
        return null;
      }
      await _tokenStore.save(next);
      return next;
    } catch (_) {
      await _tokenStore.clear();
      await onSessionExpired?.call();
      return null;
    }
  }
}
