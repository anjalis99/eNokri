import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'app/bindings/app_binding.dart';
import 'app/controllers/internet_controller.dart';
import 'app/controllers/localization_controller.dart';
import 'app/routes/app_pages.dart';
import 'app/services/app_settings_service.dart';
import 'app/services/app_translations.dart';
import 'app/services/localization_service.dart';
import 'app/services/push_notification_service.dart';
import 'app/themes/app_themes.dart';
import 'app/utils/app_utils.dart';
import 'app/utils/seeker_scroll.dart';
import 'app/utils/keyboard_dismiss_observer.dart';
import 'app/widgets/no_internet_screen.dart';
import 'core/session/session_manager.dart';
import 'employer/modules/auth/auth_controller.dart';
import 'employer/modules/main/main_controller.dart';
import 'employer/routes/app_routes.dart';
import 'employer/utils/profile_sync.dart';
import 'shared/auth/otp_lifecycle_guard.dart';
import 'shared/auth/otp_restore.dart';
import 'shared/auth/pending_otp_session.dart';
import 'shared/stability/app_stability.dart';

/// Captured once after [PendingOtpSession.init] so ScreenUtil rebuilds
/// cannot change the first route mid-startup.
late final String _appStartRoute;

Future<void> _bootstrap() async {
  // Always Light mode — ignore device dark mode.
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  await Future.wait([
    GetStorage.init(),
    GetStorage.init(SessionManager.employerBox),
  ]);
  await PendingOtpSession.init();
  await Get.putAsync<OtpLifecycleGuard>(
    () => OtpLifecycleGuard().init(),
    permanent: true,
  );

  // Employer OTP needs a controller before first frame when restoring.
  final pendingOtp = PendingOtpSession.read();
  final restoringOtp = pendingOtp != null;
  // Android presents the native splash until Flutter draws the initial route.
  _appStartRoute = pendingOtp?.route ??
      (defaultTargetPlatform == TargetPlatform.android
          ? SessionManager.splashDestination()
          : Routes.splash);
  if (pendingOtp != null && pendingOtp.isEmployer) {
    EmployerAuthController.ensureForPendingOtp(
      mobile: pendingOtp.phone,
      isLogin: pendingOtp.isLogin,
    );
  }
  // Read saved language before runApp so initial locale is correct
  final savedLang =
      GetStorage().read<String>('selectedLanguage') ??
      LocalizationService.defaultLanguage;
  await LocalizationService().init(language: savedLang);

  // Register translations and locale with GetX BEFORE runApp so .tr works
  // from the very first widget build (GetMaterialApp.initState also does this,
  // but registering here eliminates any possible timing gap).
  final appTranslations = AppTranslations();
  Get.addTranslations(appTranslations.keys);
  Get.locale = Locale(savedLang);
  Get.fallbackLocale = const Locale('en');

  final locCtrl = Get.put(LocalizationController(), permanent: true);
  locCtrl.currentLanguage.value = savedLang;

  // First frame must not wait on the network. Cached theme is applied now;
  // fresh business settings load in the background.
  final settings = AppSettingsService();
  settings.restoreCached();
  Get.put<AppSettingsService>(settings, permanent: true);
  // ignore: unawaited_futures
  settings.init();

  // Initialize push notifications in background — must NOT block the first
  // frame. On phones without Google Play services (or slow permission
  // dialogs) awaiting this kept the app stuck on the splash screen.
  // ignore: unawaited_futures
  PushNotificationService.initialize();

  runApp(const MyApp());

  // Safety net after first frame: if OEM recreate landed off OTP, jump now.
  if (restoringOtp) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      OtpRestore.goIfPending();
    });
  }
}

void main() {
  AppStability.init();
  AppStability.run(() async {
    WidgetsFlutterBinding.ensureInitialized();
    await _bootstrap();
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<AppSettingsService>();
    return ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, __) {
        return Obx(() {
          final primary = settings.primaryColor.value;
          final onPrimary = settings.textInverseColor.value;
          return GetMaterialApp(
            title: settings.appName.value,
            debugShowCheckedModeBanner: false,
            initialBinding: AppBinding(),
            // After OEM kill during SMS, open OTP directly (no splash/login restart).
            initialRoute: _appStartRoute,
            getPages: AppPages.pages,
            unknownRoute: AppPages.unknownRoute,
            theme: AppThemes.buildLightTheme(primary, onPrimary),
            // Keep darkTheme identical so OS dark mode never switches the UI.
            darkTheme: AppThemes.buildLightTheme(primary, onPrimary),
            themeMode: ThemeMode.light,
            scrollBehavior: const SeekerScrollBehavior(),
            translations: AppTranslations(),
            locale: Locale(
              Get.find<LocalizationController>().currentLanguage.value,
            ),
            fallbackLocale: const Locale('en'),
            defaultTransition: Transition.cupertino,
            transitionDuration: const Duration(milliseconds: 180),
            enableLog: false,
            logWriterCallback: defaultLogWriterCallback,
            navigatorObservers: [KeyboardDismissObserver()],
            routingCallback: (routing) {
              // Close keyboard on every navigation (push/pop) so it never
              // stays open on Profile / Job Details / non-search screens.
              AppUtils.hideKeyboard();

              if (routing?.current == Routes.home ||
                  routing?.current == AppRoutes.main) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  PushNotificationService.openPendingInbox();
                });
              }

              if (routing?.isBack != true) return;
              final previous = routing?.previous;
              if (previous == AppRoutes.editProfile ||
                  previous == AppRoutes.editCompany) {
                ProfileSync.refreshEverywhere(showLoading: false);
              }

              // Refresh only when returning to home. Opening /main already loads
              // the dashboard, and a second fetch during that first frame stalls it.
              if (routing?.current == AppRoutes.main) {
                if (!Get.isRegistered<MainController>()) return;
                Get.find<MainController>().refreshActiveTab(force: true);
              }
            },
            // Global No Internet overlay — does not push a route, so the
            // underlying navigation stack and screen state stay intact.
            builder: (context, child) {
              return Stack(
                children: [
                  child ?? const SizedBox.shrink(),
                  Obx(() {
                    if (!Get.isRegistered<InternetController>()) {
                      return const SizedBox.shrink();
                    }
                    final net = Get.find<InternetController>();
                    // Always read Rx values so Obx stays subscribed.
                    final ready = net.isReady.value;
                    final connected = net.isConnected.value;
                    if (!ready || connected) {
                      return const SizedBox.shrink();
                    }
                    return const Positioned.fill(child: NoInternetScreen());
                  }),
                ],
              );
            },
          );
        });
      },
    );
  }
}

void defaultLogWriterCallback(
  String text, {
  bool isError = false,
  bool showPrefix = true,
}) {
  if (isError) {
    debugPrint('$text');
  } else {
    debugPrint('$text');
  }
}
