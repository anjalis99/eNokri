import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

/// Global connectivity monitor for the No Internet overlay.
///
/// Link status comes from [connectivity_plus]. When Wi‑Fi/mobile is present we
/// treat the device as online (fail-open) so flaky DNS never blocks the UI.
/// Actual outages during API calls still call [markOffline].
class InternetController extends GetxController {
  final Connectivity _connectivity = Connectivity();

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _debounceTimer;
  int _checkGeneration = 0;

  /// Optimistic default until the first real check finishes.
  final RxBool isConnected = true.obs;
  final RxBool isChecking = false.obs;
  final RxBool isReady = false.obs;
  final Rx<ConnectivityResult> connectionStatus = ConnectivityResult.wifi.obs;

  bool get hasConnection => isConnected.value;

  static const Duration _lookupTimeout = Duration(seconds: 3);
  static const Duration _debounce = Duration(milliseconds: 500);

  @override
  void onInit() {
    super.onInit();
    _checkInitialConnection();
    _listenToConnectivityChanges();
  }

  @override
  void onClose() {
    _debounceTimer?.cancel();
    _subscription?.cancel();
    super.onClose();
  }

  Future<void> _checkInitialConnection() async {
    try {
      final result = await _connectivity.checkConnectivity();
      await _applyConnectivityResult(_primary(result));
    } catch (_) {
      // Keep optimistic online so startup is never blocked.
      isConnected.value = true;
    } finally {
      isReady.value = true;
    }
  }

  void _listenToConnectivityChanges() {
    _subscription = _connectivity.onConnectivityChanged.listen((results) {
      final result = _primary(results);
      // Ignore transient 'none' before the first check (Android startup).
      if (!isReady.value && result == ConnectivityResult.none) return;
      _debounceTimer?.cancel();
      _debounceTimer = Timer(_debounce, () {
        _applyConnectivityResult(result);
      });
    });
  }

  /// Public retry / force re-check used by the No Internet screen and API gate.
  Future<bool> checkConnection({bool showLoader = false}) async {
    if (showLoader) isChecking.value = true;
    try {
      final result = await _connectivity.checkConnectivity();
      await _applyConnectivityResult(_primary(result));
      return isConnected.value;
    } catch (_) {
      // Fail-open on unexpected errors — do not force the overlay.
      isConnected.value = true;
      return true;
    } finally {
      if (showLoader) isChecking.value = false;
      isReady.value = true;
    }
  }

  Future<void> _applyConnectivityResult(ConnectivityResult result) async {
    final generation = ++_checkGeneration;
    connectionStatus.value = result;

    // No link at all → definitely offline.
    if (result == ConnectivityResult.none) {
      isConnected.value = false;
      return;
    }

    // Link is up — show online immediately so the overlay never sticks
    // because of slow/blocked DNS on some networks.
    isConnected.value = true;

    // Soft reachability: only flip to offline if we can prove no internet
    // (e.g. captive portal). Failure of the probe keeps us online (fail-open).
    final reachable = await _hasInternetAccess();
    if (generation != _checkGeneration) return; // stale check
    if (!reachable) {
      // Re-check link: if still none, go offline; otherwise stay online.
      try {
        final again = await _connectivity.checkConnectivity();
        if (generation != _checkGeneration) return;
        if (_primary(again) == ConnectivityResult.none) {
          isConnected.value = false;
        }
        // Link still present → keep online (DNS/HTTP probe may be blocked).
      } catch (_) {
        // keep online
      }
    }
  }

  ConnectivityResult _primary(List<ConnectivityResult> results) {
    if (results.isEmpty) return ConnectivityResult.none;
    return results.firstWhere(
      (r) => r != ConnectivityResult.none,
      orElse: () => ConnectivityResult.none,
    );
  }

  /// Lightweight probe. Returns true when internet is confirmed.
  /// Returns false only when the probe clearly fails — callers must fail-open.
  Future<bool> _hasInternetAccess() async {
    // Prefer HTTP 204 probe (works better than DNS on many mobile networks).
    try {
      final client = HttpClient()..connectionTimeout = _lookupTimeout;
      try {
        final request = await client
            .getUrl(Uri.parse('https://clients3.google.com/generate_204'))
            .timeout(_lookupTimeout);
        final response = await request.close().timeout(_lookupTimeout);
        await response.drain<List<int>>();
        if (response.statusCode == 204 || response.statusCode == 200) {
          return true;
        }
      } finally {
        client.close(force: true);
      }
    } catch (_) {
      // fall through to DNS
    }

    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(_lookupTimeout);
      if (result.isNotEmpty && result.first.rawAddress.isNotEmpty) {
        return true;
      }
    } catch (_) {}

    return false;
  }

  /// Mark offline immediately (e.g. from ApiService after a confirmed
  /// network failure) so the overlay appears without waiting for the stream.
  void markOffline() {
    isReady.value = true;
    isConnected.value = false;
  }
}
