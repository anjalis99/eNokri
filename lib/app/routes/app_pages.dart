import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ohoenokri/app/bindings/education_binding.dart';
import 'package:ohoenokri/app/views/account/education_view.dart';
import '../bindings/job_request_detail_binding.dart';
import '../bindings/job_request_form_binding.dart';
import '../bindings/my_job_requests_binding.dart';
import '../bindings/job_preferences_binding.dart';
import '../views/account/job_preferences_view.dart';
import 'package:ohoenokri/app/views/my_jobs/MyJobsDetails.dart';
import '../bindings/account_binding.dart';
import '../bindings/auth_binding.dart';
import '../bindings/notification_binding.dart';
import '../bindings/premium_binding.dart';
import '../views/premium/payment_history_view.dart';
import '../views/premium/premium_plans_view.dart';
import '../views/premium/premium_success_view.dart';
import '../views/notifications/notification_view.dart';
import '../bindings/category_jobs_binding.dart';
import '../bindings/category_subs_binding.dart';
import '../bindings/recommended_jobs_binding.dart';
import '../bindings/create_profile_binding.dart';
import '../bindings/home_binding.dart';
import '../bindings/info_page_binding.dart';
import '../bindings/job_detail_binding.dart';
import '../bindings/otp_binding.dart';
import '../bindings/personal_info_binding.dart';
import '../bindings/skills_binding.dart';
import '../bindings/splash_binding.dart';
import '../bindings/work_experience_binding.dart';
import '../controllers/auth_controller.dart';
import '../controllers/localization_controller.dart';
import '../views/account/account_view.dart';
import '../views/account/faq_view.dart';
import '../views/account/legal_content_view.dart';
import '../views/account/job_request_detail_view.dart';
import '../views/account/my_job_requests_view.dart';
import '../views/account/personal_info_view.dart';
import '../views/account/skills_view.dart';
import '../views/account/work_experience_view.dart';
import '../views/auth/login_view.dart';
import '../views/auth/otp_view.dart';
import '../views/auth/register_view.dart';
import '../views/auth/seeker_intro_view.dart';
import '../bindings/search_jobs_binding.dart';
import '../views/category/category_jobs_view.dart';
import '../views/category/category_subs_view.dart';
import '../views/category/recommended_jobs_view.dart';
import '../views/home_view.dart';
import '../views/search/search_view.dart';
import '../views/job_detail/job_detail_view.dart';
import '../views/job_request/job_request_form_view.dart';
import '../views/language/language_view.dart';
import '../views/profile/create_profile_view.dart';
import '../views/splash/splash_view.dart';
import '../views/auth/welcome_view.dart';
import '../../shared/auth/account_selection_view.dart';
import '../../employer/routes/app_pages.dart';
import '../../core/session/account_type.dart';
import '../../core/session/session_manager.dart';

abstract class Routes {
  static const String splash = '/splash';
  static const String language = '/language';
  static const String register = '/register';
  static const String login = '/login';
  static const String otp = '/otp';
  static const String createProfile = '/create-profile';
  static const String home = '/home';
  static const String jobDetail = '/job-detail';
  static const String myJobDetail = '/my_job-detail';
  static const String account = '/account';
  static const String personalInfo = '/personal-info';
  static const String workExperience = '/work-experience';
  static const String education = '/education';
  static const String skills = '/skills';
  static const String categorySubs = '/category-subs';
  static const String categoryJobs = '/category-jobs';
  static const String recommendedJobs = '/recommended-jobs';
  static const String privacyPolicy = '/privacy-policy';
  static const String termsConditions = '/terms-conditions';
  static const String aboutUs = '/about-us';
  static const String faq = '/faq';
  static const String jobPreferences = '/job-preferences';
  static const String searchJobs = '/search-jobs';
  static const String notifications = '/notifications';
  static const String jobRequestForm = '/job-request-form';
  static const String myJobRequests = '/my-job-requests';
  static const String jobRequestDetail = '/job-request-detail';
  static const String accountSelection = '/account-selection';
  static const String welcome = '/welcome';
  static const String seekerIntro = '/seeker-intro';
  static const String premiumPlans = '/premium-plans';
  static const String premiumSuccess = '/premium-success';
  static const String paymentHistory = '/payment-history';
}

class _SeekerAuthMiddleware extends GetMiddleware {
  @override
  RouteSettings? redirect(String? route) {
    if (SessionManager.activeType == AccountType.user &&
        SessionManager.hasUserSession) {
      return null;
    }
    return const RouteSettings(name: Routes.login);
  }
}

abstract class AppPages {
  static final pages = [
    GetPage(
      name: Routes.splash,
      page: () => const SplashView(),
      binding: SplashBinding(),
    ),
    GetPage(
      name: Routes.language,
      page: () => const LanguageView(),
      binding: BindingsBuilder(() {
        if (!Get.isRegistered<LocalizationController>()) {
          Get.lazyPut<LocalizationController>(() => LocalizationController());
        }
      }),
    ),
    GetPage(
      name: Routes.welcome,
      page: () => const WelcomeView(),
    ),
    GetPage(
      name: Routes.accountSelection,
      page: () => const AccountSelectionView(),
    ),
    GetPage(
      name: Routes.seekerIntro,
      page: () => const SeekerIntroView(),
    ),
    GetPage(
      name: Routes.register,
      page: () => const RegisterView(),
      binding: AuthBinding(tag: AuthController.registerTag),
    ),
    GetPage(
      name: Routes.login,
      page: () => const LoginView(),
      binding: AuthBinding(tag: AuthController.loginTag),
    ),
    GetPage(
      name: Routes.otp,
      page: () => const OtpView(),
      binding: OtpBinding(),
      // Instant open after SMS return / OEM kill — no intermediate flash.
      transition: Transition.noTransition,
    ),
    GetPage(
      name: Routes.createProfile,
      page: () => const CreateProfileView(),
      binding: CreateProfileBinding(),
    ),
    GetPage(
      name: Routes.home,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const HomeView(),
      binding: HomeBinding(),
    ),
    GetPage(
      name: Routes.jobDetail,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const JobDetailView(),
      binding: JobDetailBinding(),
    ),
    GetPage(
      name: Routes.myJobDetail,
      page: () => const MyJobDetail(),
      middlewares: [_SeekerAuthMiddleware()],
    ),
    GetPage(
      name: Routes.account,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const AccountView(),
      binding: AccountBinding(),
    ),
    GetPage(
      name: Routes.personalInfo,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const PersonalInfoView(),
      binding: PersonalInfoBinding(),
    ),
    GetPage(
      name: Routes.workExperience,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const WorkExperienceView(),
      binding: WorkExperienceBinding(),
    ),
    GetPage(
      name: Routes.education,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const EducationView(),
      binding: EducationBinding(),
    ),
    GetPage(
      name: Routes.skills,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const SkillsView(),
      binding: SkillsBinding(),
    ),
    GetPage(
      name: Routes.categorySubs,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const CategorySubsView(),
      binding: CategorySubsBinding(),
    ),
    GetPage(
      name: Routes.categoryJobs,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const CategoryJobsView(),
      binding: CategoryJobsBinding(),
    ),
    GetPage(
      name: Routes.recommendedJobs,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const RecommendedJobsView(),
      binding: RecommendedJobsBinding(),
    ),
    GetPage(
      name: Routes.searchJobs,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const SearchView(),
      binding: SearchJobsBinding(),
    ),
    GetPage(
      name: Routes.privacyPolicy,
      page: () => const LegalContentView(),
      binding: InfoPageBinding(),
    ),
    GetPage(
      name: Routes.termsConditions,
      page: () => const LegalContentView(),
      binding: InfoPageBinding(),
    ),
    GetPage(
      name: Routes.aboutUs,
      page: () => const LegalContentView(),
      binding: InfoPageBinding(),
    ),
    GetPage(
      name: Routes.faq,
      page: () => const FaqView(),
      binding: InfoPageBinding(),
    ),
    GetPage(
      name: Routes.jobPreferences,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const JobPreferencesView(),
      binding: JobPreferencesBinding(),
    ),
    GetPage(
      name: Routes.notifications,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const NotificationView(),
      binding: NotificationBinding(),
    ),
    GetPage(
      name: Routes.jobRequestForm,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const JobRequestFormView(),
      binding: JobRequestFormBinding(),
    ),
    GetPage(
      name: Routes.myJobRequests,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const MyJobRequestsView(),
      binding: MyJobRequestsBinding(),
    ),
    GetPage(
      name: Routes.jobRequestDetail,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const JobRequestDetailView(),
      binding: JobRequestDetailBinding(),
    ),
    GetPage(
      name: Routes.premiumPlans,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const PremiumPlansView(),
      binding: PremiumBinding(),
    ),
    GetPage(
      name: Routes.premiumSuccess,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const PremiumSuccessView(),
      binding: PremiumBinding(),
    ),
    GetPage(
      name: Routes.paymentHistory,
      middlewares: [_SeekerAuthMiddleware()],
      page: () => const PaymentHistoryView(),
      binding: PremiumBinding(),
    ),
    ...EmployerPages.routes,
  ];

  static final unknownRoute = GetPage(
    name: '/notfound',
    page: () => Scaffold(
      appBar: AppBar(title: Text('page_not_found'.tr)),
      body: Center(child: Text('page_not_found'.tr)),
    ),
  );
}

final pages = [
  GetPage(
    name: Routes.splash,
    page: () => const SplashView(),
    binding: SplashBinding(),
  ),
  GetPage(
    name: Routes.language,
    page: () => const LanguageView(),
    binding: BindingsBuilder(() {
      if (!Get.isRegistered<LocalizationController>()) {
        Get.lazyPut<LocalizationController>(() => LocalizationController());
      }
    }),
  ),
  GetPage(
    name: Routes.register,
    page: () => const RegisterView(),
    binding: AuthBinding(tag: AuthController.registerTag),
  ),
  GetPage(
    name: Routes.login,
    page: () => const LoginView(),
    binding: AuthBinding(tag: AuthController.loginTag),
  ),
  GetPage(name: Routes.otp, page: () => const OtpView(), binding: OtpBinding()),
  GetPage(
    name: Routes.createProfile,
    page: () => const CreateProfileView(),
    binding: CreateProfileBinding(),
  ),
  GetPage(
    name: Routes.home,
    page: () => const HomeView(),
    binding: HomeBinding(),
  ),
];

final unknownRoute = GetPage(
  name: '/notfound',
  page: () => Scaffold(
    appBar: AppBar(title: Text('page_not_found'.tr)),
    body: Center(child: Text('page_not_found'.tr)),
  ),
);

class AppMiddlewares {
  static List<GetMiddleware> getMiddlewares() {
    return [
      // Add your middleware here
    ];
  }
}
