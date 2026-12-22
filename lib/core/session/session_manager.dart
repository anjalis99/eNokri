import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../../app/data/user_storage.dart';
import '../../app/routes/app_pages.dart';
import '../../employer/routes/app_routes.dart';
import '../../employer/storage/app_preferences.dart';
import 'account_type.dart';

/// Cross-role session helper. User and Employer tokens live in separate
/// GetStorage boxes; this only tracks which role is currently active.
class SessionManager {
  SessionManager._();

  static const employerBox = 'employer';

  static const _kActive = 'active_account_type';
  static const _kLanguageOnboarded = 'language_onboarded';

  static final _box = GetStorage();

  static AccountType? get activeType {
    final raw = _box.read<String>(_kActive);
    if (raw == 'employer') return AccountType.employer;
    if (raw == 'user') return AccountType.user;
    return null;
  }

  static void setActive(AccountType type) {
    _box.write(
      _kActive,
      type == AccountType.employer ? 'employer' : 'user',
    );
  }

  static void clearActive() => _box.remove(_kActive);

  /// Local alert ownership persists across token refresh and process restart.
  static String? notificationOwnerId(AccountType role) {
    if (notificationSessionKey(role) == null) return null;
    final id = role == AccountType.user
        ? UserStorage().userId
        : AppPreferences.getUserId();
    if (id == null || id.trim().isEmpty) return null;
    return '${role.name}:$id';
  }

  /// Identity for in-flight inbox operations. Never include this value in logs.
  static String? notificationSessionKey(AccountType role) {
    if (activeType != role) return null;
    if (role == AccountType.user) {
      final user = UserStorage();
      if (!user.isLoggedIn || user.token.isEmpty) return null;
      return 'user:${user.userId}:${user.token}';
    }
    final token = AppPreferences.getToken();
    if (!hasEmployerSession || token == null || token.isEmpty) return null;
    return 'employer:${AppPreferences.getUserId()}:$token';
  }

  static bool get hasUserSession => UserStorage().isLoggedIn;

  static bool get hasEmployerSession => AppPreferences.isLoggedIn();

  static bool get isLanguageOnboarded =>
      _box.read<bool>(_kLanguageOnboarded) ?? false;

  static void setLanguageOnboarded() =>
      _box.write(_kLanguageOnboarded, true);

  /// Splash destination after the delay.
  static String splashDestination() {
    final type = activeType;
    if (type == AccountType.user && hasUserSession) {
      return Routes.home;
    }
    if (type == AccountType.employer && hasEmployerSession) {
      return AppPreferences.isProfileComplete()
          ? AppRoutes.main
          : AppRoutes.profileSetup;
    }
    // Active role expired (e.g. employer 401) — stay on that role's login.
    // Never fall through to the other role's home/session.
    if (type == AccountType.employer) return AppRoutes.login;
    if (type == AccountType.user) return Routes.login;

    if (hasUserSession) {
      setActive(AccountType.user);
      return Routes.home;
    }
    if (hasEmployerSession) {
      setActive(AccountType.employer);
      return AppPreferences.isProfileComplete()
          ? AppRoutes.main
          : AppRoutes.profileSetup;
    }
    if (!isLanguageOnboarded) return Routes.language;
    return Routes.welcome;
  }

  static void logoutUser() {
    UserStorage().clear();
    if (activeType == AccountType.user) clearActive();
    Get.offAllNamed(Routes.accountSelection);
  }

  static void logoutEmployer({String destination = Routes.accountSelection}) {
    AppPreferences.clearAll();
    if (activeType == AccountType.employer) clearActive();
    Get.offAllNamed(destination);
  }

  static bool _redirectingUser401 = false;

  /// Clear the User session and send them to User login (not Employer).
  static void handleUserUnauthorized() {
    if (activeType != AccountType.user || !hasUserSession) return;
    final route = Get.currentRoute;
    const authRoutes = {
      Routes.login,
      Routes.register,
      Routes.otp,
      Routes.splash,
      Routes.language,
      Routes.createProfile,
      Routes.accountSelection,
      Routes.welcome,
    };
    if (authRoutes.contains(route)) return;
    if (_redirectingUser401) return;

    _redirectingUser401 = true;
    UserStorage().clear();
    if (activeType == AccountType.user) clearActive();
    Future.microtask(() {
      try {
        if (activeType == null && !hasUserSession && Get.currentRoute != Routes.login) {
          Get.offAllNamed(Routes.login);
        }
      } finally {
        _redirectingUser401 = false;
      }
    });
  }
}
