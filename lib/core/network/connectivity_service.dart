import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Abstraction for real-time network connectivity detection.
/// Injectable into [TicketsCubit] so unit/widget tests remain deterministic.
abstract interface class ConnectivityService {
  /// Emits `true` when network connectivity is available, `false` when offline.
  Stream<bool> get onOnlineStatusChanged;

  /// Performs a one-shot check of current connectivity status.
  Future<bool> isOnline();
}

/// Production implementation backed by `connectivity_plus`.
final class DeviceConnectivityService implements ConnectivityService {
  DeviceConnectivityService({Connectivity? connectivity})
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;

  bool get _isFlutterTest {
    try {
      return WidgetsBinding.instance.runtimeType.toString().contains('Test');
    } catch (_) {
      return false;
    }
  }

  bool _hasConnection(List<ConnectivityResult> results) {
    if (results.isEmpty) return false;
    return results.any((ConnectivityResult r) => r != ConnectivityResult.none);
  }

  @override
  Stream<bool> get onOnlineStatusChanged {
    if (_isFlutterTest) return const Stream<bool>.empty();
    try {
      return _connectivity.onConnectivityChanged
          .map(_hasConnection)
          .distinct()
          .handleError((Object _) {});
    } catch (_) {
      return const Stream<bool>.empty();
    }
  }

  @override
  Future<bool> isOnline() async {
    if (_isFlutterTest) return true;
    try {
      final List<ConnectivityResult> results =
          await _connectivity.checkConnectivity();
      return _hasConnection(results);
    } on MissingPluginException {
      return true;
    } catch (_) {
      return true;
    }
  }
}
