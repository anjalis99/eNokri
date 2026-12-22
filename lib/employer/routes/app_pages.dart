import 'package:get/get.dart';
import '../modules/auth/screens/login_screen.dart';
import '../modules/auth/screens/signup_screen.dart';
import '../modules/auth/screens/employer_intro_screen.dart';
import '../modules/auth/screens/otp_screen.dart';
import '../modules/profile_setup/profile_setup_binding.dart';
import '../modules/profile_setup/profile_setup_screen.dart';
import '../modules/company_registration/company_reg_binding.dart';
import '../modules/company_registration/company_reg_screen.dart';
import '../modules/company_registration/verification_pending_screen.dart';
import '../modules/main/main_binding.dart';
import '../modules/main/main_screen.dart';
import '../modules/jobs/jobs_binding.dart';
import '../modules/jobs/screens/create_job_screen.dart';
import '../modules/jobs/screens/job_detail_screen.dart';
import '../modules/jobs/screens/job_search_screen.dart';
import '../modules/candidates/candidates_binding.dart';
import '../modules/candidates/screens/candidate_detail_screen.dart';
import '../modules/candidates/screens/application_detail_screen.dart';
import '../modules/profile/profile_binding.dart';
import '../modules/profile/profile_screen.dart';
import '../modules/profile/screens/edit_profile_screen.dart';
import '../modules/profile/screens/edit_company_screen.dart';
import '../modules/profile/screens/hr_info_screen.dart';
import '../modules/saved_candidates/saved_candidates_screen.dart';
import '../modules/notifications/notifications_binding.dart';
import '../modules/notifications/notifications_screen.dart';
import '../modules/language/language_binding.dart';
import '../modules/language/language_screen.dart';
import '../modules/settings/settings_binding.dart';
import '../modules/settings/settings_screen.dart';
import '../modules/settings/static_page_screen.dart';
import '../modules/job_requests/screens/job_request_detail_screen.dart';
import '../modules/job_requests/job_request_detail_controller.dart';
import '../modules/hired/screens/hired_detail_screen.dart';
import '../modules/hired/hired_detail_controller.dart';
import '../modules/subscription/subscription_binding.dart';
import '../modules/subscription/subscription_screen.dart';
import '../modules/about/about_screen.dart';
import '../routes/app_routes.dart';
import '../routes/auth_middleware.dart';

class EmployerPages {
  EmployerPages._();

  static final routes = [
    GetPage(
      name: AppRoutes.employerIntro,
      page: () => const EmployerIntroScreen(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginScreen(),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: AppRoutes.signup,
      page: () => const SignupScreen(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.otpVerification,
      page: () => const OtpScreen(),
      // Instant open after SMS return / OEM kill — no intermediate flash.
      transition: Transition.noTransition,
    ),
    GetPage(
      name: AppRoutes.profileSetup,
      page: () => const ProfileSetupScreen(),
      binding: ProfileSetupBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.companyRegistration,
      page: () => const CompanyRegScreen(),
      binding: CompanyRegBinding(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.verificationPending,
      page: () => const VerificationPendingScreen(),
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: AppRoutes.main,
      page: () => const MainScreen(),
      binding: MainBinding(),
      middlewares: [AuthMiddleware()],
      transition: Transition.fadeIn,
    ),
    GetPage(
      name: AppRoutes.createJob,
      page: () => const CreateJobScreen(),
      binding: JobsBinding(),
      middlewares: [AuthMiddleware()],
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.editJob,
      page: () => const CreateJobScreen(),
      binding: JobsBinding(),
      middlewares: [AuthMiddleware()],
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.jobDetail,
      page: () => const JobDetailScreen(),
      middlewares: [AuthMiddleware()],
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.candidateDetail,
      page: () => const CandidateDetailScreen(),
      binding: CandidatesBinding(),
      middlewares: [AuthMiddleware()],
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.applicationDetail,
      page: () => const ApplicationDetailScreen(),
      middlewares: [AuthMiddleware()],
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.profile,
      page: () => const ProfileScreen(),
      binding: ProfileBinding(),
      middlewares: [AuthMiddleware()],
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.editProfile,
      page: () => const EditProfileScreen(),
      binding: ProfileBinding(),
      middlewares: [AuthMiddleware()],
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.editCompany,
      page: () => const EditCompanyScreen(),
      binding: ProfileBinding(),
      middlewares: [AuthMiddleware()],
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.hrInformation,
      page: () => const HrInfoScreen(),
      middlewares: [AuthMiddleware()],
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.savedCandidates,
      page: () => const SavedCandidatesScreen(),
      middlewares: [AuthMiddleware()],
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.notifications,
      page: () => const NotificationsScreen(),
      binding: NotificationsBinding(),
      middlewares: [AuthMiddleware()],
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.settings,
      page: () => const SettingsScreen(),
      binding: SettingsBinding(),
      middlewares: [AuthMiddleware()],
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.language,
      page: () => const LanguageScreen(),
      binding: LanguageBinding(),
      middlewares: [AuthMiddleware()],
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.staticPage,
      page: () => const StaticPageScreen(),
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.jobSearch,
      page: () => const JobSearchScreen(),
      middlewares: [AuthMiddleware()],
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.jobRequestDetail,
      page: () => const JobRequestDetailScreen(),
      binding: BindingsBuilder(() {
        if (Get.isRegistered<EmployerJobRequestDetailController>()) {
          Get.delete<EmployerJobRequestDetailController>(force: true);
        }
        Get.put(EmployerJobRequestDetailController());
      }),
      middlewares: [AuthMiddleware()],
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.hiredDetail,
      page: () => const HiredDetailScreen(),
      binding: BindingsBuilder(() {
        if (Get.isRegistered<HiredDetailController>()) {
          Get.delete<HiredDetailController>(force: true);
        }
        Get.put(HiredDetailController());
      }),
      middlewares: [AuthMiddleware()],
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.subscription,
      page: () => const SubscriptionScreen(),
      binding: SubscriptionBinding(),
      middlewares: [AuthMiddleware()],
      transition: Transition.rightToLeft,
    ),
    GetPage(
      name: AppRoutes.about,
      page: () => const AboutScreen(),
      transition: Transition.rightToLeft,
    ),
  ];
}
