import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:get_storage/get_storage.dart';
import 'package:path_provider/path_provider.dart';

import '../../app/routes/app_pages.dart';
import '../../employer/constants/app_constants.dart';
import '../../employer/routes/app_routes.dart';

/// Survives OEM process death (Xiaomi/POCO HyperOS often kills app when SMS opens).
///
/// Triple write: GetStorage + support-dir JSON + documents-dir JSON, all with
/// flush:true so aggressive OEM kills still restore OTP on next cold start.
class PendingOtpSession {
  PendingOtpSession._();

  static const _key = 'pending_otp_session_v1';
  /// Long window so OTP from another phone/SIM still restores after waiting.
  static const ttl = Duration(minutes: 45);

  static final _box = GetStorage();
  static final List<File> _files = [];

  static Future<void> init() async {
    _files.clear();
    try {
      final support = await getApplicationSupportDirectory();
      _files.add(File('${support.path}/$_key.json'));
    } catch (_) {}
    try {
      final docs = await getApplicationDocumentsDirectory();
      _files.add(File('${docs.path}/$_key.json'));
    } catch (_) {}

    // Warm memory from any durable file if present.
    final fromFile = _readAnyFile();
    if (fromFile != null) {
      _box.write(_key, fromFile);
    }
  }

  static DateTime _defaultResendAt() =>
      DateTime.now().add(const Duration(seconds: AppConstants.otpResendSeconds));

  static DateTime? _parseResendAt(Map<String, dynamic>? map) {
    if (map == null) return null;
    return DateTime.tryParse(map['resendAvailableAt']?.toString() ?? '');
  }

  /// Seconds left until Resend is allowed (wall-clock; survives background).
  static int remainingResendSeconds() {
    final at = _parseResendAt(_rawMap());
    if (at == null) return 0;
    return math.max(0, at.difference(DateTime.now()).inSeconds);
  }

  static void saveUser({
    required String phone,
    required bool isRegister,
    Map<String, dynamic>? otpData,
    bool restartResendCooldown = false,
    DateTime? resendAvailableAt,
  }) {
    final existing = _rawMap();
    final at = restartResendCooldown
        ? _defaultResendAt()
        : (resendAvailableAt ??
            _parseResendAt(existing) ??
            _defaultResendAt());
    _persist({
      'role': 'user',
      'phone': phone,
      'isRegister': isRegister,
      'isLogin': !isRegister,
      'otpData': otpData ?? <String, dynamic>{},
      'savedAt': DateTime.now().toIso8601String(),
      'resendAvailableAt': at.toIso8601String(),
    });
  }

  static void saveEmployer({
    required String mobile,
    required bool isLogin,
    bool restartResendCooldown = false,
    DateTime? resendAvailableAt,
  }) {
    final existing = _rawMap();
    final at = restartResendCooldown
        ? _defaultResendAt()
        : (resendAvailableAt ??
            _parseResendAt(existing) ??
            _defaultResendAt());
    _persist({
      'role': 'employer',
      'phone': mobile,
      'isRegister': !isLogin,
      'isLogin': isLogin,
      'otpData': <String, dynamic>{},
      'savedAt': DateTime.now().toIso8601String(),
      'resendAvailableAt': at.toIso8601String(),
    });
  }

  static void _persist(Map<String, dynamic> map) {
    _box.write(_key, map);
    final encoded = jsonEncode(map);
    for (final file in _files) {
      try {
        file.parent.createSync(recursive: true);
        file.writeAsStringSync(encoded, flush: true);
      } catch (_) {}
    }
  }

  static Map<String, dynamic>? _readAnyFile() {
    for (final file in _files) {
      try {
        if (!file.existsSync()) continue;
        final raw = jsonDecode(file.readAsStringSync());
        if (raw is Map) return Map<String, dynamic>.from(raw);
      } catch (_) {}
    }
    return null;
  }

  static Map<String, dynamic>? _rawMap() {
    final fromMemory = _box.read(_key);
    if (fromMemory is Map) {
      return Map<String, dynamic>.from(fromMemory);
    }
    return _readAnyFile();
  }

  static PendingOtpData? read() {
    final map = _rawMap();
    if (map == null) return null;

    final savedAt =
        DateTime.tryParse(map['savedAt']?.toString() ?? '') ??
        DateTime.fromMillisecondsSinceEpoch(0);
    if (DateTime.now().difference(savedAt) > ttl) {
      clear();
      return null;
    }
    final phone = map['phone']?.toString() ?? '';
    if (phone.isEmpty) {
      clear();
      return null;
    }
    return PendingOtpData(
      isEmployer: map['role']?.toString() == 'employer',
      phone: phone,
      isRegister: map['isRegister'] == true,
      isLogin: map['isLogin'] != false,
      otpData: Map<String, dynamic>.from(
        (map['otpData'] as Map?) ?? const {},
      ),
      savedAt: savedAt,
      resendAvailableAt: _parseResendAt(map),
    );
  }

  /// Cold-start route: skip splash so SMS-return does not look like a full restart.
  static String initialRoute() {
    final pending = read();
    if (pending == null) return Routes.splash;
    return pending.route;
  }

  static bool get hasPending => read() != null;

  static void touch({Map<String, dynamic>? otpData}) {
    final current = read();
    if (current == null) return;
    // Preserve resendAvailableAt — do NOT restart the cooldown on background/resume.
    if (current.isEmployer) {
      saveEmployer(
        mobile: current.phone,
        isLogin: current.isLogin,
        restartResendCooldown: false,
        resendAvailableAt: current.resendAvailableAt,
      );
    } else {
      saveUser(
        phone: current.phone,
        isRegister: current.isRegister,
        otpData: otpData ?? current.otpData,
        restartResendCooldown: false,
        resendAvailableAt: current.resendAvailableAt,
      );
    }
  }

  /// Call from AppLifecycle pause/inactive so OEM kill still has durable state.
  static void flush() {
    final map = _rawMap();
    if (map == null) return;
    _persist(map);
  }

  static void clearRegistration({required bool isEmployer}) {
    final pending = read();
    if (pending != null && pending.isRegister && pending.isEmployer == isEmployer) {
      clear();
    }
  }

  static void clear() {
    _box.remove(_key);
    for (final file in _files) {
      try {
        if (file.existsSync()) file.deleteSync();
      } catch (_) {}
    }
  }
}

class PendingOtpData {
  final bool isEmployer;
  final String phone;
  final bool isRegister;
  final bool isLogin;
  final Map<String, dynamic> otpData;
  final DateTime savedAt;
  final DateTime? resendAvailableAt;

  const PendingOtpData({
    required this.isEmployer,
    required this.phone,
    required this.isRegister,
    required this.isLogin,
    required this.otpData,
    required this.savedAt,
    this.resendAvailableAt,
  });

  String get route =>
      isEmployer ? AppRoutes.otpVerification : Routes.otp;

  Map<String, dynamic> toUserArgs() => {
        'phone': phone,
        'isRegister': isRegister,
        'otpData': otpData,
        'restored': true,
      };

  Map<String, dynamic> toEmployerArgs(String authTag) => {
        'mobile': phone,
        'isLogin': isLogin,
        'authTag': authTag,
        'restored': true,
      };
}
