import 'jobs_query_params.dart';

class ApiConfig {
  static final ApiConfig _instance = ApiConfig._internal();

  factory ApiConfig() {
    return _instance;
  }

  ApiConfig._internal();

  // Dynamic base URL - can be changed at runtime
  String _baseUrl = 'https://ohoenokri.com/api/v1';

  // Initialize with base URL (optional, default is already set)
  void init({String? baseUrl}) {
    _baseUrl = baseUrl ?? 'https://ohoenokri.com/api/v1';
  }

  // Get current base URL
  String get baseUrl => _baseUrl;

  // Update base URL dynamically
  void setBaseUrl(String newUrl) {
    _baseUrl = newUrl;
  }

  // API Endpoints
  static const String sendOtpEndpoint = '/auth/mobile/send-otp'; // Register OTP
  static const String loginSendOtpEndpoint =
      '/auth/login/send-otp'; // Login OTP
  static const String verifyOtpEndpoint =
      '/auth/mobile/verify-otp'; // Register verify
  static const String loginVerifyOtpEndpoint =
      '/auth/login/verify-otp'; // Login verify
  static const String resendOtpEndpoint =
      '/auth/mobile/resend-otp'; // Register resend
  static const String loginResendOtpEndpoint =
      '/auth/login/resend-otp'; // Login resend
  static const String loginEndpoint = '/auth/mobile/login';
  static const String registerEndpoint = '/auth/register';
  static const String profileEndpoint = '/profile'; // GET profile
  static const String profileUpdateEndpoint =
      '/profile/update'; // POST update profile
  static const String profileDeleteEndpoint =
      '/profile/delete'; // POST delete account
  static String citiesAllEndpoint({String? search, int perPage = 722}) {
    final params = <String>['all=1', 'per_page=$perPage'];
    if (search != null && search.trim().isNotEmpty) {
      params.add('search=${Uri.encodeQueryComponent(search.trim())}');
    }
    return '/cities?${params.join('&')}';
  }

  static String localitiesEndpoint(
    int cityId, {
    String? search,
    int perPage = 100,
    int page = 1,
  }) {
    final cappedPerPage = perPage.clamp(1, 100);
    final params = <String>[
      'city_id=$cityId',
      'all=1',
      'per_page=$cappedPerPage',
      'page=$page',
    ];
    if (search != null && search.trim().isNotEmpty) {
      params.add('search=${Uri.encodeQueryComponent(search.trim())}');
    }
    return '/localities?${params.join('&')}';
  }

  static const String homeEndpoint = '/home';
  static const String jobsNewCountEndpoint = '/jobs/new-count';
  static const String jobsMarkSeenEndpoint = '/jobs/mark-seen';

  static const String bannersEndpoint = '/banners?type=user';
  static const String jobCategoriesEndpoint = '/job-categories?tree=1';
  /// `{id}` = category or subcategory id. Page 1 includes recommendations.
  static String categoryJobsEndpoint(int id) => '/job-categories/$id/jobs';
  static String categoryRecommendedJobsEndpoint(int id) =>
      '/job-categories/$id/recommended-jobs';
  static const String appFeaturesEndpoint = '/app/features';

  /// Job Request form categories (employer tree — has full list)
  static const String employerCategoriesEndpoint =
      '/employer/categories?tree=1';
  static const String businessSettingsEndpoint = '/business-settings';
  static const String workExperiencesEndpoint = '/profile/work-experiences';
  static String workExperienceUpdateEndpoint(int id) =>
      '/profile/work-experiences/$id/update';
  static String workExperienceDeleteEndpoint(int id) =>
      '/profile/work-experiences/$id';
  static const String certificationsEndpoint = '/certifications';
  static const String educationEndpoint = '/profile/education';
  static const String educationUpdateEndpoint = '/profile/education/update';
  static const String jobPreferencesEndpoint = '/profile/job-preferences';
  static const String jobPreferencesUpdateEndpoint =
      '/profile/job-preferences/update';
  static const String jobPreferencesResumeDeleteEndpoint =
      '/profile/job-preferences/resume';
  static const String skillsListEndpoint = '/skills'; // GET all skills
  static const String profileSkillsEndpoint =
      '/profile/skills'; // GET user selected skills
  static const String profileSkillsUpdateEndpoint =
      '/profile/skills/update'; // POST update selected skills
  static const String newJobNotificationsEndpoint =
      '/profile/new-job-notifications';
  static const String newJobNotificationsUpdateEndpoint =
      '/profile/new-job-notifications/update';
  static const String availabilityEndpoint = '/profile/availability';
  static const String availabilityUpdateEndpoint =
      '/profile/availability/update';

  // Jobs — see JobsQueryParams for full filter support
  static String jobsEndpoint({
    int? categoryId,
    int? subcategoryId,
    String? search,
    int page = 1,
    int perPage = 20,
  }) {
    return JobsQueryParams(
      categoryId: categoryId,
      subcategoryId: subcategoryId,
      search: search,
      page: page,
      perPage: perPage,
    ).toEndpoint();
  }

  static String jobDetailEndpoint(int id) => '/jobs/$id';
  static String jobApplyEndpoint(int id) => '/jobs/$id/apply';

  // My Applications
  static String myApplicationsEndpoint({int page = 1, int perPage = 20}) =>
      '/my-applications?page=$page&per_page=$perPage';

  // Notifications
  static String notificationsEndpoint({int perPage = 20}) =>
      '/notifications?per_page=$perPage';
  static String notificationReadEndpoint(int id) => '/notifications/$id/read';
  static const String notificationsReadAllEndpoint = '/notifications/read-all';
  static const String notificationsClearAllEndpoint = '/notifications/clear-all';
  static const String notificationsUnreadEndpoint = '/notifications/unread-count';

  // Messaging - respond to employer
  static String jobRespondEndpoint(int jobId) => '/jobs/$jobId/user-response';

  // Job filter (legacy — home filter sheet)
  static const String filterOptionsEndpoint =
      '/jobs/apply-filter?include_options=1&per_page=1';
  static const String applyFilterEndpoint = '/jobs/apply-filter';

  // Job filters API (All Jobs — options + apply, separate from /jobs)
  static const String jobFiltersOptionsEndpoint = '/jobs/filters/options';
  static String jobFiltersOptionsSearchEndpoint(String cityQuery) =>
      '/jobs/filters/options?city=${Uri.encodeQueryComponent(cityQuery.trim())}';

  // User job requirements (job requests)
  static const String userJobRequirementsEndpoint = '/user-job-requirements';
  static String userJobRequirementDetailEndpoint(int id) =>
      '/user-job-requirements/$id';
  static String userJobRequirementCancelEndpoint(int id) =>
      '/user-job-requirements/$id/cancel';

  // Premium subscriptions (seeker)
  static const String subscriptionPlansEndpoint = '/subscriptions/plans';
  static const String subscriptionCurrentEndpoint = '/subscriptions/current';
  static const String subscriptionExpiryAlertEndpoint =
      '/subscriptions/expiry-alert';
  static const String subscriptionHistoryEndpoint = '/subscriptions/history';
  static const String subscriptionBuyEndpoint = '/subscriptions/buy';

  /// Same Razorpay account as the employer subscription flow.
  static const String razorpayKey = 'rzp_live_U2kTwVyZI4xwEa';
}
