import '../utils/helpers.dart';

/// Employer register / login navigation from admin-approval response keys.
class RegistrationAccess {
  RegistrationAccess._();

  static String? _tokenFrom(Map<String, dynamic> data) {
    final raw = data['token'];
    if (raw == null) return null;
    final token = raw.toString().trim();
    return token.isEmpty ? null : token;
  }

  static String verificationStatusOf(Map<String, dynamic> data) {
    final top = data['verification_status']?.toString().trim().toLowerCase();
    if (top != null && top.isNotEmpty) return top;
    final employer = data['employer'];
    if (employer is Map) {
      final fromEmployer = (employer['verification_status'] ??
              employer['status'] ??
              '')
          .toString()
          .trim()
          .toLowerCase();
      if (fromEmployer.isNotEmpty) return fromEmployer;
    }
    return '';
  }

  /// Register `/register/profile` decision.
  ///
  /// Rules:
  /// - Admin approval ON / pending flags → Login + pending message (never Home)
  /// - Admin approval OFF + can_login + token → Home
  static RegistrationNav decideAfterRegister(
    Map<String, dynamic> data, {
    required bool requireApproval,
    required bool autoApprove,
    required bool settingsLoaded,
    String message = '',
  }) {
    final pending = Helpers.asBool(data['pending_admin_approval']) ||
        Helpers.asBool(data['pending_approval']);
    final hasCanLogin = data.containsKey('can_login');
    final canLogin = Helpers.asBool(data['can_login']);
    final token = _tokenFrom(data);
    final status = verificationStatusOf(data);
    final statusBlocksHome =
        status == 'pending' || status == 'rejected' || status == 'unverified';
    final msg = message.toLowerCase();
    final messageSaysPending = msg.contains('admin approval') ||
        msg.contains('wait for admin');

    // ── ALWAYS block Home when approval is required ──
    if (requireApproval ||
        pending ||
        statusBlocksHome ||
        messageSaysPending) {
      return RegistrationNav.pending;
    }
    if (hasCanLogin && !canLogin) {
      return RegistrationNav.pending;
    }

    // ── Home only when login is explicitly allowed + token ──
    if (canLogin && token != null) {
      return RegistrationNav.home;
    }

    // Toggle OFF (auto-approve): token alone is enough when settings say so
    if (settingsLoaded &&
        autoApprove &&
        !requireApproval &&
        token != null &&
        !pending &&
        !statusBlocksHome) {
      return RegistrationNav.home;
    }

    return RegistrationNav.messageOnly;
  }

  /// Login `/login/verify-otp` — block home when pending.
  static bool isLoginBlocked(
    Map<String, dynamic> data, {
    bool requireApproval = false,
  }) {
    final pending = Helpers.asBool(data['pending_approval']) ||
        Helpers.asBool(data['pending_admin_approval']);
    final status = verificationStatusOf(data);
    final statusBlocks = status == 'pending' ||
        status == 'rejected' ||
        status == 'unverified';
    final hasCanLogin = data.containsKey('can_login');
    final canLogin = Helpers.asBool(data['can_login']);
    return pending ||
        statusBlocks ||
        (hasCanLogin && !canLogin) ||
        (requireApproval && !canLogin);
  }
}

enum RegistrationNav { pending, home, messageOnly }
