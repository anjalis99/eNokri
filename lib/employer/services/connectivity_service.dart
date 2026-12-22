import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';

import '../../app/controllers/internet_controller.dart';

/// Global connectivity monitor — single listener for the whole app.
///
/// Uses [connectivity_plus] for link changes and a short DNS lookup to verify
/// real internet (Wi‑Fi/mobile connected but no data still counts as offline).
class ConnectivityService extends GetxService {
  static ConnectivityService get to => Get.find<ConnectivityService>();

  final Connectivity _connectivity = Connectivity();

  final isOnline = true.obs;
  final isChecking = false.obs;
  final showNoInternet = false.obs;

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _debounce;
  int _verifyGen = 0;

  static const _debounceDuration = Duration(milliseconds: 500);
  static const _lookupTimeout = Duration(seconds: 3);

  bool get hasInternet => isOnline.value;

  @override
  void onInit() {
    super.onInit();
    _subscription = _connectivity.onConnectivityChanged.listen(_onConnectivityChanged);
    // Initial check without blocking app start.
    unawaited(verifyInternet());
  }

  @override
  void onClose() {
    _debounce?.cancel();
    _subscription?.cancel();
    super.onClose();
  }

  void _onConnectivityChanged(List<ConnectivityResult> results) {
    _debounce?.cancel();
    _debounce = Timer(_debounceDuration, () {
      unawaited(verifyInternet());
    });
  }

  /// Force-show the overlay (e.g. from Dio when connection is lost mid-request).
  void showNoInternetOverlay() {
    isOnline.value = false;
    showNoInternet.value = true;
    _syncUserOverlay(online: false);
  }

  /// Hide overlay and mark online (used after successful verify).
  void hideNoInternetOverlay() {
    isOnline.value = true;
    showNoInternet.value = false;
    _syncUserOverlay(online: true);
  }

  /// Manual retry from the No Internet screen.
  Future<void> retry() async {
    await verifyInternet(forceChecking: true);
  }

  /// Verifies link + actual reachability. Updates [isOnline] / [showNoInternet].
  Future<bool> verifyInternet({bool forceChecking = false}) async {
    final gen = ++_verifyGen;
    if (forceChecking || showNoInternet.value) {
      isChecking.value = true;
    }

    try {
      final results = await _connectivity.checkConnectivity();
      if (gen != _verifyGen) return isOnline.value;

      final hasLink = results.any((r) => r != ConnectivityResult.none);
      if (!hasLink) {
        _applyOffline();
        return false;
      }

      final reachable = await _hasRealInternet();
      if (gen != _verifyGen) return isOnline.value;

      if (reachable) {
        hideNoInternetOverlay();
        return true;
      }

      _applyOffline();
      return false;
    } catch (_) {
      if (gen != _verifyGen) return isOnline.value;
      // Ambiguous failure while previously online: don't flash overlay.
      // If already showing offline UI, keep it.
      if (showNoInternet.value) {
        _applyOffline();
        return false;
      }
      return isOnline.value;
    } finally {
      if (gen == _verifyGen) {
        isChecking.value = false;
      }
    }
  }

  void _applyOffline() {
    isOnline.value = false;
    showNoInternet.value = true;
    _syncUserOverlay(online: false);
  }

  void _syncUserOverlay({required bool online}) {
    if (!Get.isRegistered<InternetController>()) return;
    final net = Get.find<InternetController>();
    if (online) {
      net.isConnected.value = true;
    } else {
      net.markOffline();
    }
  }

  /// DNS lookup proves packets can leave the device (not just local Wi‑Fi).
  Future<bool> _hasRealInternet() async {
    try {
      final result = await InternetAddress.lookup('google.com')
          .timeout(_lookupTimeout);
      return result.isNotEmpty && result.first.rawAddress.isNotEmpty;
    } on SocketException {
      return false;
    } on TimeoutException {
      return false;
    } catch (_) {
      return false;
    }
  }
}
