// ignore_for_file: constant_identifier_names

class ApiConstants {
  ApiConstants._();

  // Base URL — update to your API server
  static const String baseUrl = 'https://ohoenokri.com/api/v1';

  static const String employerSettings = '/employer/settings';

  // Auth — Register flow
  static const String registerSendOtp = '/auth/employer/register/send-otp';
  static const String registerVerifyOtp = '/auth/employer/register/verify-otp';
  static const String registerResendOtp = '/auth/employer/register/resend-otp';
  static const String registerProfile = '/auth/employer/register/profile';

  // Auth — Login flow
  static const String sendOtp = '/auth/employer/login/send-otp';
  static const String verifyOtp = '/auth/employer/login/verify-otp';
  static const String resendOtp = '/auth/employer/login/resend-otp';
  static const String register = '/auth/employer/register';
  static const String login = '/auth/employer/login';
  static const String logout = '/auth/employer/logout';
  static const String refreshToken = '/auth/refresh-token';

  // Profile
  static const String employer = '/employer';
  static const String employerProfile = '/employer/profile';
  static const String updateProfile = '/employer/profile/update';
  static const String personalUpdate = '/employer/profile/personal/update';
  static const String uploadProfilePhoto = '/employer/profile/photo';
  static const String hrProfile = '/employer/profile/hr';
  static const String hrUpdate = '/employer/profile/hr';

  // Company
  static const String companyRegister = '/employer/company/register';
  static const String companyProfile = '/employer/profile/company';
  static const String companyProfileUpdate = '/employer/profile/company/update';
  static const String updateCompany = '/employer/company/update';
  static const String uploadCompanyLogo = '/employer/company/logo';
  static const String uploadCompanyPhoto = '/employer/company/photo';
  static const String uploadDocument = '/employer/company/document';

  // Jobs
  static const String jobs = '/employer/jobs';
  static const String createJob = '/employer/jobs/create';
  static const String updateJob = '/employer/jobs'; // PUT /jobs/{id}
  static const String jobDetail = '/employer/jobs'; // GET /jobs/{id}
  static const String duplicateJob = '/employer/jobs/duplicate';
  static const String pauseJob = '/employer/jobs/pause';
  static const String closeJob = '/employer/jobs/close';
  static const String activateJob = '/employer/jobs/activate';
  static const String deleteJob = '/employer/jobs'; // DELETE /jobs/{id}
  // POST /employer/jobs/{id}/toggle-status
  static const String applyFilter = '/employer/jobs/apply-filter';
  static String toggleJobStatus(String jobId) =>
      '/employer/jobs/$jobId/toggle-status';
  static String duplicateJobById(String jobId) =>
      '/employer/jobs/$jobId/duplicate';
  static String updateJobById(String jobId) => '/employer/jobs/$jobId/update';

  // Candidates
  static const String candidates = '/employer/candidates';
  static const String candidateDetail =
      '/employer/candidates'; // GET /candidates/{id}
  static const String shortlistCandidate = '/employer/candidates/shortlist';
  static const String rejectCandidate = '/employer/candidates/reject';
  static const String reviewCandidate = '/employer/candidates/review';
  static const String saveCandidate = '/employer/candidates/save';
  static const String downloadResume = '/employer/candidates/resume/download';
  // POST /employer/jobs/{jobId}/applications/{appId}/status
  static String applicationStatus(String jobId, String appId) =>
      '/employer/jobs/$jobId/applications/$appId/status';
  // GET /employer/jobs/{jobId}/applications/{appId}
  static String applicationDetail(String jobId, String appId) =>
      '/employer/jobs/$jobId/applications/$appId';
  // POST /employer/jobs/{jobId}/applications/{appId}/message
  static String applicationMessage(String jobId, String appId) =>
      '/employer/jobs/$jobId/applications/$appId/message';

  // Dashboard
  static const String employerDashboard = '/employer/dashboard';
  static const String dashboardStats = '/employer/dashboard/stats';

  // Notifications
  static const String notifications = '/employer/notifications';
  static String markNotificationRead(String id) =>
      '/employer/notifications/$id/read';
  static const String markAllRead = '/employer/notifications/read-all';
  static const String clearAllNotifications = '/employer/notifications/clear-all';
  static const String notificationsUnread = '/employer/notifications/unread-count';

  // Candidates
  static const String savedCandidates = '/employer/saved-candidates';
  static String savedCandidate(String userId) =>
      '/employer/saved-candidates/${Uri.encodeComponent(userId)}';

  // Support
  static const String supportTickets = '/employer/support/tickets';
  static const String createTicket = '/employer/support/tickets/create';
  static const String faq = '/employer/support/faq';

  // Subscriptions
  static const String subscriptionPlans = '/employer/subscriptions/plans';
  static const String currentSubscription = '/employer/subscriptions/current';

  /// Preferred create-order path (may 404 on some API builds).
  static const String createSubscriptionOrder =
      '/employer/subscriptions/create-order';
  static const String subscriptionOrder = '/employer/subscriptions/order';
  static const String subscriptionCheckout = '/employer/subscriptions/checkout';
  static const String buySubscription = '/employer/subscriptions/buy';

  // User Requirements (Job Requests)
  static const String userRequirements = '/employer/user-requirements';
  static String userRequirementDetail(String id) =>
      '/employer/user-requirements/$id';
  static String userRequirementStatus(String id) =>
      '/employer/user-requirements/$id/status';

  // Hired staff (employer) — hired user-requirements
  // Note: /hired-employers is a USER-token route; employer must use this.
  static const String hiredEmployers = '/employer/user-requirements';
  static String hiredEmployerDetail(String id) =>
      '/employer/user-requirements/$id';

  // Banners
  static const String banners = '/banners';

  // About / Features
  static const String employerFeatures = '/employer/features';

  // Meta
  static const String jobCategories = '/meta/job-categories';

  static const String employerCategories = '/employer/categories';
  static const String industryTypes = '/employer/industry-categories';
  static const String skills = '/meta/skills';
  static const String cities = '/cities';
  static const String localities = '/localities';
  static const String states = '/states';
}
