import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

enum NetworkStatus {
  disconnected,
  connectedNoInternet,
  online,
}

class ConnectivityService {
  final Connectivity _connectivity;

  /// Optional test harness override
  static bool? overrideIsOnline;

  ConnectivityService([Connectivity? connectivity])
      : _connectivity = connectivity ?? Connectivity();

  // Cached state to prevent redundant lookups
  bool _lastVerifiedOnline = true;
  DateTime? _lastCheckTime;
  static const Duration _cacheTtl = Duration(seconds: 4);

  final StreamController<bool> _connectivityController =
      StreamController<bool>.broadcast();

  StreamSubscription<List<ConnectivityResult>>? _osSubscription;

  void _initStream() {
    _osSubscription ??= _connectivity.onConnectivityChanged.listen((results) async {
      if (overrideIsOnline != null) {
        _connectivityController.add(overrideIsOnline!);
        return;
      }

      final hasInterface = _isConnected(results);
      if (!hasInterface) {
        _lastVerifiedOnline = false;
        _lastCheckTime = DateTime.now();
        _connectivityController.add(false);
      } else {
        final online = await _verifyActualInternet();
        _lastVerifiedOnline = online;
        _lastCheckTime = DateTime.now();
        _connectivityController.add(online);
      }
    });
  }

  Stream<bool> get connectivityStream {
    _initStream();
    return _connectivityController.stream;
  }

  /// Primary check: verifies both hardware interface AND true internet reachability.
  Future<bool> hasConnection() async {
    if (overrideIsOnline != null) {
      return overrideIsOnline!;
    }

    // Return cached reachability if within TTL
    if (_lastCheckTime != null &&
        DateTime.now().difference(_lastCheckTime!) < _cacheTtl) {
      return _lastVerifiedOnline;
    }

    try {
      final results = await _connectivity.checkConnectivity();
      if (!_isConnected(results)) {
        _lastVerifiedOnline = false;
        _lastCheckTime = DateTime.now();
        return false;
      }

      final reachable = await _verifyActualInternet();
      _lastVerifiedOnline = reachable;
      _lastCheckTime = DateTime.now();
      return reachable;
    } catch (_) {
      return _lastVerifiedOnline;
    }
  }

  /// Fast, non-blocking check to determine if the local device has any network interface up.
  Future<bool> hasNetworkInterface() async {
    try {
      final results = await _connectivity.checkConnectivity();
      return _isConnected(results);
    } catch (_) {
      return false;
    }
  }

  Future<bool> _verifyActualInternet() async {
    if (kIsWeb) return true;

    // In unit test runner, skip actual DNS/socket calls to maintain hermetic test execution
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      return true;
    }

    try {
      // 1. Lightweight DNS lookup with 2000ms timeout
      final result = await InternetAddress.lookup('dns.google')
          .timeout(const Duration(milliseconds: 2000));
      if (result.isNotEmpty && result.first.rawAddress.isNotEmpty) {
        return true;
      }
    } catch (_) {
      // 2. Fallback to secondary root resolver with 1500ms timeout
      try {
        final fallback = await InternetAddress.lookup('one.one.one.one')
            .timeout(const Duration(milliseconds: 1500));
        if (fallback.isNotEmpty && fallback.first.rawAddress.isNotEmpty) {
          return true;
        }
      } catch (_) {
        return false;
      }
    }
    return false;
  }

  bool _isConnected(List<ConnectivityResult> results) {
    if (results.isEmpty) return false;
    return results.any((result) =>
        result == ConnectivityResult.mobile ||
        result == ConnectivityResult.wifi ||
        result == ConnectivityResult.ethernet ||
        result == ConnectivityResult.vpn);
  }

  void dispose() {
    _osSubscription?.cancel();
    _connectivityController.close();
  }
}
