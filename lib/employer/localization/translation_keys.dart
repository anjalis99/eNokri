// ignore_for_file: constant_identifier_names

/// All localization keys. Use these constants — never hardcode string keys.
class TKeys {
  TKeys._();

  // App
  static const String appName = 'app_name';
  static const String appTagline = 'app_tagline';

  // Language
  static const String selectLanguage = 'select_language';
  static const String selectLanguageSubtitle = 'select_language_subtitle';
  static const String english = 'english';
  static const String hindi = 'hindi';
  static const String continueText = 'continue_text';

  // Auth
  static const String loginTitle = 'login_title';
  static const String loginSubtitle = 'login_subtitle';
  static const String signupTitle = 'signup_title';
  static const String signupSubtitle = 'signup_subtitle';
  static const String mobileNumber = 'mobile_number';
  static const String mobileHint = 'mobile_hint';
  static const String agreeTerms = 'agree_terms';
  static const String andText = 'and_text';
  static const String otpSentInfo = 'otp_sent_info';
  static const String termsService = 'terms_service';
  static const String dataProcessing = 'data_processing';
  static const String getOtp = 'get_otp';
  static const String noAccount = 'no_account';
  static const String signUp = 'sign_up';
  static const String haveAccount = 'have_account';
  static const String login = 'login';

  // OTP
  static const String verificationTitle = 'verification_title';
  static const String verificationSubtitle = 'verification_subtitle';
  static const String logIn = 'log_in';
  static const String resend = 'resend';
  static const String otpSentTo = 'otp_sent_to';
  static const String otpVerifiedSuccessfully = 'otp_verified_successfully';

  // Profile Setup
  static const String createProfile = 'create_profile';
  static const String createProfileSubtitle = 'create_profile_subtitle';
  static const String uploadPhoto = 'upload_photo';
  static const String uploadPhotoHint = 'upload_photo_hint';
  static const String fullName = 'full_name';
  static const String fullNameHint = 'full_name_hint';
  static const String contactNumber = 'contact_number';
  static const String emailId = 'email_id';
  static const String emailHint = 'email_hint';
  static const String address = 'address';
  static const String addressHint = 'address_hint';
  static const String aadharPanCard = 'aadhar_pan_card';
  static const String upload = 'upload';

  // Company
  static const String companyRegTitle = 'company_reg_title';
  static const String companyName = 'company_name';
  static const String companyNameHint = 'company_name_hint';
  static const String businessType = 'business_type';
  static const String companyAddress = 'company_address';
  static const String companyWebsite = 'company_website';
  static const String companyWebsiteHint = 'company_website_hint';
  static const String hrDetails = 'hr_details';
  static const String hrName = 'hr_name';
  static const String hrEmail = 'hr_email';
  static const String gstNumber = 'gst_number';
  static const String gstOptional = 'gst_optional';
  static const String companyLogo = 'company_logo';
  static const String companyPhoto = 'company_photo';
  static const String companySize = 'company_size';
  static const String industryCategory = 'industry_category';
  static const String companyDescription = 'company_description';
  static const String submit = 'submit';
  static const String verificationPending = 'verification_pending';
  static const String verificationPendingMsg = 'verification_pending_msg';

  // Dashboard
  static const String dashboard = 'dashboard';
  static const String refreshDashboard = 'employer_refresh_dashboard';
  static const String welcome = 'welcome';
  static const String activeJobs = 'active_jobs';
  static const String closedJobs = 'closed_jobs';
  static const String totalApplications = 'total_applications';
  static const String shortlisted = 'shortlisted';
  static const String interviewsScheduled = 'interviews_scheduled';
  static const String recentJobs = 'recent_jobs';
  static const String viewAll = 'view_all';

  // Jobs
  static const String jobs = 'jobs';
  static const String myJobs = 'my_jobs';
  static const String createJob = 'create_job';
  static const String editJob = 'edit_job';
  static const String jobTitle = 'job_title';
  static const String jobCategory = 'job_category';
  static const String jobDescription = 'job_description';
  static const String skills = 'skills';
  static const String qualification = 'qualification';
  static const String experience = 'experience';
  static const String salaryRange = 'salary_range';
  static const String jobLocation = 'job_location';
  static const String jobType = 'job_type';
  static const String targetAudience = 'target_audience';
  static const String selectAudience = 'select_audience';
  static const String audienceProfessional = 'audience_professional';
  static const String audienceNonprofessional = 'audience_nonprofessional';
  static const String audienceBoth = 'audience_both';
  static const String openings = 'openings';
  static const String increaseOpenings = 'increase_openings';
  static const String decreaseOpenings = 'decrease_openings';
  static const String postJob = 'post_job';
  static const String jobActive = 'job_active';
  static const String jobPaused = 'job_paused';
  static const String jobClosed = 'job_closed';
  static const String pauseJob = 'pause_job';
  static const String closeJob = 'close_job';
  static const String activateJob = 'activate_job';
  static const String duplicateJob = 'duplicate_job';
  static const String deleteJob = 'delete_job';
  static const String noJobsYet = 'no_jobs_yet';

  // Candidates
  static const String candidates = 'candidates';
  static const String allCandidates = 'all_candidates';
  static const String applied = 'applied';
  static const String underReview = 'under_review';
  static const String rejected = 'rejected';
  static const String shortlistCandidate = 'shortlist_candidate';
  static const String rejectCandidate = 'reject_candidate';
  static const String saveCandidate = 'save_candidate';
  static const String unsaveCandidate = 'unsave_candidate';
  static const String candidateSaved = 'candidate_saved';
  static const String candidateUnsaved = 'candidate_unsaved';
  static const String candidateBookmarkMissingId = 'candidate_bookmark_missing_id';
  static const String viewResume = 'view_resume';
  static const String downloadResume = 'download_resume';
  static const String noCandidatesYet = 'no_candidates_yet';

  // Notifications
  static const String notifications = 'notifications';
  static const String markAllRead = 'mark_all_read';
  static const String noNotificationsYet = 'no_notifications_yet';

  // Profile
  static const String profile = 'profile';
  static const String editProfile = 'edit_profile';
  static const String companyProfile = 'company_profile';
  static const String save = 'save';

  // Settings
  static const String settings = 'settings';
  static const String language = 'language';
  static const String theme = 'theme';
  static const String lightTheme = 'light_theme';
  static const String darkTheme = 'dark_theme';
  static const String systemTheme = 'system_theme';
  static const String notifications2 = 'notifications_settings';
  static const String shareApp = 'share_app';
  static const String privacyPolicy = 'privacy_policy';
  static const String termsConditions = 'terms_conditions';
  static const String logout = 'logout';
  static const String logoutConfirm = 'logout_confirm';
  static const String logoutMessage = 'logout_message';
  static const String accountSettings = 'account_settings';
  static const String deleteAccount = 'delete_account';
  static const String appVersion = 'app_version';

  // Static / Legal pages (Settings screen)
  static const String appearance = 'appearance';
  static const String about = 'about';
  static const String aboutUs = 'about_us';
  static const String employerPolicy = 'employer_policy';

  // Help & Support
  static const String helpSupport = 'help_support';
  static const String faq = 'faq';
  static const String contactUs = 'contact_us';
  static const String raiseTicket = 'raise_ticket';
  static const String ticketSubject = 'ticket_subject';
  static const String ticketDescription = 'ticket_description';
  static const String submitTicket = 'submit_ticket';

  // Common
  static const String loading = 'loading';
  static const String retry = 'retry';
  static const String cancel = 'cancel';
  static const String ok = 'ok';
  static const String yes = 'yes';
  static const String no = 'no';
  static const String error = 'error';
  static const String success = 'success';
  static const String noInternet = 'no_internet';
  static const String noInternetMsg = 'no_internet_msg';
  static const String somethingWentWrong = 'something_went_wrong';
  static const String oops = 'oops';
  static const String noInternetConnection = 'no_internet_connection';
  static const String checkConnectionTryAgain = 'check_connection_try_again';
  static const String sessionExpired = 'session_expired';
  static const String requestTimedOut = 'request_timed_out';
  static const String accountNotFound = 'account_not_found';
  static const String resourceNotFoundFriendly = 'resource_not_found_friendly';
  static const String accessDeniedFriendly = 'access_denied_friendly';
  static const String invalidRequestFriendly = 'invalid_request_friendly';
  static const String serverErrorFriendly = 'server_error_friendly';
  static const String tooManyAttempts = 'too_many_attempts';
  static const String candidateAlreadyHiredByOther =
      'candidate_already_hired_by_other';
  static const String hireRequirementNotFound =
      'hire_requirement_not_found';
  static const String acceptTermsRequired = 'accept_terms_required';
  static const String otpIncomplete = 'otp_incomplete';
  static const String otpResentEnterNew = 'otp_resent_enter_new';
  static const String invalidOtp = 'invalid_otp';
  static const String loginFailed = 'login_failed';
  static const String optional = 'optional';
  static const String required = 'required';
  static const String search = 'search';
  static const String filter = 'filter';
  static const String clear = 'clear';
  static const String apply = 'apply';
  static const String from = 'from';
  static const String to = 'to';
  static const String perMonth = 'per_month';
  static const String applications = 'applications';

  // Extra keys
  static const String location = 'location';
  static const String salaryMin = 'salary_min';
  static const String salaryMax = 'salary_max';
  static const String update = 'update';
  static const String jobDetail = 'job_detail';
  static const String termsOfService = 'terms_of_service';
  static const String pausedJobs = 'paused_jobs';

  // Dashboard new stats
  static const String totalActiveJobs = 'total_active_jobs';
  static const String totalApplicants = 'total_applicants';
  static const String shortlistedApplicants = 'shortlisted_applicants';
  static const String hiredApplicants = 'hired_applicants';

  // Home & navigation
  static const String home = 'home';
  static const String inactiveJobs = 'inactive_jobs';
  static const String jobRequests = 'job_requests';
  static const String jobRequestsSubtitle = 'job_requests_subtitle';
  static const String noJobRequests = 'no_job_requests';
  static const String jobRequestDate = 'job_request_date';
  static const String jobRequestDetail = 'job_request_detail';
  static const String hiredCandidates = 'hired_candidates';
  static const String hiredCandidatesSubtitle = 'hired_candidates_subtitle';
  static const String noHiredCandidates = 'no_hired_candidates';
  static const String hiredCandidateDetail = 'hired_candidate_detail';
  static const String additionalInfo = 'additional_info';
  static const String createByCategories = 'create_by_categories';

  // Job categories
  static const String catDriver = 'cat_driver';
  static const String catPlumber = 'cat_plumber';
  static const String catElectrician = 'cat_electrician';
  static const String catTeacher = 'cat_teacher';
  static const String catAccountant = 'cat_accountant';
  static const String catManager = 'cat_manager';

  // Confirmation dialogs
  static const String confirmActivateJob = 'confirm_activate_job';
  static const String confirmDeactivateJob = 'confirm_deactivate_job';
  static const String confirmDuplicateJob = 'confirm_duplicate_job';
  static const String yesDuplicate = 'yes_duplicate';
  static const String activeJobTitle = 'active_job_title';
  static const String inactiveJobTitle = 'inactive_job_title';

  // Job Detail Screen
  static const String jobDetailsTitle = 'job_details_title';
  static const String totalSubmissions = 'total_submissions';
  static const String jobDescriptionLabel = 'job_description_label';
  static const String requiredQualifications = 'required_qualifications';
  static const String requiredSkills = 'required_skills';
  static const String readMore = 'read_more';
  static const String readLess = 'read_less';
  static const String candidatesAppliedSection = 'candidates_applied_section';
  static const String shortlist = 'shortlist';
  static const String reject = 'reject';
  static const String candidateShortlisted = 'candidate_shortlisted';
  static const String failedToShortlist = 'failed_to_shortlist';
  static const String candidateRejected = 'candidate_rejected';
  static const String failedToReject = 'failed_to_reject';
  static const String shortlistDialogTitle = 'shortlist_dialog_title';
  static const String shortlistDialogMessage = 'shortlist_dialog_message';
  static const String rejectDialogTitle = 'reject_dialog_title';
  static const String rejectDialogMessage = 'reject_dialog_message';
  static const String rejectOrderTitle = 'reject_order_title';
  static const String reasonForRejecting = 'reason_for_rejecting';
  static const String writeHint = 'write_hint';

  static const String exitApp = 'exit_app';
  static const String exitAppMessage = 'exit_app_message';
  static const String pressBackToExit = 'press_back_to_exit';

  // Personal profile & HR
  static const String personalInformation = 'personal_information';
  static const String personalInfoUpdatedSuccess = 'personal_info_updated_success';
  static const String profileUpdatedSuccess = 'profile_updated_success';
  static const String updateProfile = 'update_profile';
  static const String yourName = 'your_name';
  static const String name = 'name';
  static const String emailRequired = 'email_required';
  static const String takePhoto = 'take_photo';
  static const String chooseFromGallery = 'choose_from_gallery';
  static const String hrInformation = 'hr_information';
  static const String hrInfoUpdatedSuccess = 'hr_info_updated_success';
  static const String hrInfoSaveUnconfirmed = 'hr_info_save_unconfirmed';
  static const String hrEmailRequired = 'hr_email_required';
  static const String savedCandidates = 'saved_candidates';
  static const String subscriptionPlans = 'subscription_plans';

  // Profile setup documents
  static const String idDocumentType = 'id_document_type';
  static const String panCard = 'pan_card';
  static const String aadhaarCard = 'aadhaar_card';
  static const String panCardDocument = 'pan_card_document';
  static const String aadhaarFront = 'aadhaar_front';
  static const String aadhaarBack = 'aadhaar_back';
  static const String fileSelected = 'file_selected';
  static const String uploadPdf = 'upload_pdf';
  static const String imageOrPdfHint = 'image_or_pdf_hint';
  static const String panDocumentRequired = 'pan_document_required';
  static const String aadhaarBothRequired = 'aadhaar_both_required';
  static const String registrationSuccessful = 'registration_successful';
  static const String registerSubmittedSuccessfully =
      'register_submitted_successfully';
  static const String registrationFailed = 'registration_failed';
  static const String pendingAdminApproval = 'pending_admin_approval';

  // City / Tehsil (locality)
  static const String state = 'state';
  static const String city = 'city';
  static const String tehsil = 'tehsil';
  static const String selectState = 'select_state';
  static const String selectCity = 'select_city';
  static const String selectTehsil = 'select_tehsil';
  static const String selectStateTitle = 'select_state_title';
  static const String selectCityTitle = 'select_city_title';
  static const String selectTehsilTitle = 'select_tehsil_title';
  static const String stateRequired = 'state_required';
  static const String cityRequired = 'city_required';
  static const String tehsilRequired = 'tehsil_required';
  static const String selectStateFirst = 'select_state_first';
  static const String selectCityFirst = 'select_city_first';
  static const String noStatesAvailable = 'no_states_available';
  static const String noCitiesAvailable = 'no_cities_available';
  static const String noLocalitiesAvailable = 'no_localities_available';
  static const String failedToLoadStates = 'failed_to_load_states';
  static const String failedToLoadCities = 'failed_to_load_cities';
  static const String failedToLoadLocalities = 'failed_to_load_localities';
  static const String failedToLoadCategories = 'failed_to_load_categories';
  static const String allCategories = 'all_categories';
  static const String searchPlaceholder = 'search_placeholder';
  static const String noOptionsAvailable = 'no_options_available';
  static const String noResultsFound = 'no_results_found';

  // Candidate details
  static const String candidateDetails = 'candidate_details';
  static const String unknown = 'unknown';
  static const String appliedOn = 'applied_on';
  static const String bio = 'bio';
  static const String applicationMessage = 'application_message';
  static const String rejectionReason = 'rejection_reason';
  static const String candidateRejectionReason = 'candidate_rejection_reason';
  static const String applicationDetails = 'application_details';
  static const String expertiseAndSkills = 'expertise_and_skills';
  static const String workExperience = 'work_experience';
  static const String resume = 'resume';
  static const String pdfDocument = 'pdf_document';
  static const String messages = 'messages';
  static const String noMessagesYet = 'no_messages_yet';
  static const String sendMessage = 'send_message';
  static const String messageToCandidateHint = 'message_to_candidate_hint';
  static const String hire = 'hire';
  static const String hireUnavailableForAccount = 'hire_unavailable_for_account';
  static const String messageAlreadySent = 'message_already_sent';
  static const String hireDialogTitle = 'hire_dialog_title';
  static const String hireDialogMessage = 'hire_dialog_message';
  static const String underReviewDialogTitle = 'under_review_dialog_title';
  static const String underReviewDialogMessage = 'under_review_dialog_message';
  static const String messageSent = 'message_sent';

  // Dashboard extras
  static const String searchJobsHint = 'search_jobs_hint';
  static const String searchJobsOrCityHint = 'search_jobs_or_city_hint';
  static const String searchByCity = 'search_by_city';
  static const String allCities = 'all_cities';
  static const String jobsSection = 'jobs_section';
  static const String noSearchResults = 'no_search_results';
  static const String tryDifferentKeywordOrCity = 'try_different_keyword_or_city';
  static const String noActiveJobsYet = 'no_active_jobs_yet';
  static const String untitled = 'untitled';
  static const String jobInactive = 'job_inactive';
  static const String newJobActivity = 'new_job_activity';
  static const String appliedCount = 'applied_count';
  static const String shortlistedCount = 'shortlisted_count';
  static const String hiredCount = 'hired_count';
  static const String more = 'more';
  static const String applyFilterTitle = 'apply_filter_title';
  static const String preferredJobCategory = 'preferred_job_category';
  static const String select = 'select';
  static const String enter = 'enter';
  static const String fullTime = 'full_time';
  static const String partTime = 'part_time';
  static const String selectCategory = 'select_category';
  static const String selectSubcategory = 'select_subcategory';
  static const String subcategory = 'subcategory';
  static const String pleaseSelectCategory = 'please_select_category';
  static const String pleaseSelectSubcategory = 'please_select_subcategory';
  static const String yourInfoSafe = 'your_info_safe';
  static const String employer = 'employer';
  static const String helloGreeting = 'hello_greeting';
  static const String heroEmployerTagline = 'hero_employer_tagline';

  // Home redesign
  static const String quickAccess = 'quick_access';
  static const String postNewJobTitle = 'post_new_job_title';
  static const String postNewJobSubtitle = 'post_new_job_subtitle';
  static const String jobOnOffTipTitle = 'job_on_off_tip_title';
  static const String jobOnOffTipSubtitle = 'job_on_off_tip_subtitle';
  static const String jobToggleHint = 'job_toggle_hint';
  static const String noInactiveJobsYet = 'no_inactive_jobs_yet';
  static const String promoTitle = 'promo_title';
  static const String promoSubtitle = 'promo_subtitle';
  static const String promoCta = 'promo_cta';
  static const String browseCategories = 'browse_categories';
  static const String viewProfile = 'view_profile';
  static const String seeAll = 'see_all';
  static const String seeMore = 'see_more';
  static const String loadMore = 'load_more';

  // About screen
  static const String aboutHeaderTitle = 'about_header_title';
  static const String aboutTagline = 'about_tagline';
  static const String aboutUsTitle = 'about_us_title';
  static const String aboutUsBody = 'about_us_body';
  static const String ourMissionTitle = 'our_mission_title';
  static const String ourMissionBody = 'our_mission_body';
  static const String whyChooseUsTitle = 'why_choose_us_title';
  static const String whyChooseUsBody = 'why_choose_us_body';
  static const String whatYouCanDoTitle = 'what_you_can_do_title';
  static const String whatYouCanDoBody = 'what_you_can_do_body';
  static const String ourCommitmentTitle = 'our_commitment_title';
  static const String ourCommitmentBody = 'our_commitment_body';
  static const String featureVerifiedTitle = 'feature_verified_title';
  static const String featureVerifiedDesc = 'feature_verified_desc';
  static const String featureManageTitle = 'feature_manage_title';
  static const String featureManageDesc = 'feature_manage_desc';
  static const String featureSecureTitle = 'feature_secure_title';
  static const String featureSecureDesc = 'feature_secure_desc';

  // Company edit
  static const String companyProfileUpdated = 'company_profile_updated';
  static const String camera = 'camera';
  static const String gallery = 'gallery';
  static const String selectIndustry = 'select_industry';
  static const String industryType = 'industry_type';
  static const String enterEmailAddress = 'enter_email_address';
  static const String companyAddressHint = 'company_address_hint';
  static const String companySizeHint = 'company_size_hint';
  static const String companyDescriptionHint = 'company_description_hint';
  static const String companyWebsiteOptional = 'company_website_optional';

  // Create Job form
  static const String jobTitleHint = 'job_title_hint';
  static const String jobTitleRequired = 'job_title_required';
  static const String jobDescriptionHintOptional = 'job_description_hint_optional';
  static const String requiredSkillsHintOptional = 'required_skills_hint_optional';
  static const String skillsCommaHint = 'skills_comma_hint';
  static const String requirementsAndPay = 'requirements_and_pay';
  static const String experienceHint = 'experience_hint';
  static const String experienceRequiredMsg = 'experience_required_msg';
  static const String salaryRangePerMonth = 'salary_range_per_month';
  static const String salaryMinShort = 'salary_min_short';
  static const String salaryMaxShort = 'salary_max_short';
  static const String salaryMinRequired = 'salary_min_required';
  static const String salaryMaxRequired = 'salary_max_required';
  static const String salaryMustBeLessThanMax = 'salary_must_be_less_than_max';
  static const String salaryMustBeGreaterThanMin = 'salary_must_be_greater_than_min';
  static const String selectJobType = 'select_job_type';
  static const String jobTypeContract = 'job_type_contract';
  static const String openingsRequired = 'openings_required';
  static const String openingsInvalid = 'openings_invalid';
  static const String jobLocationHint = 'job_location_hint';
  static const String applicationDeadline = 'application_deadline';
  static const String lastDateToApply = 'last_date_to_apply';
  static const String dateHint = 'date_hint';
  static const String updateJob = 'update_job';
  static const String createJobFormSubtitle = 'create_job_form_subtitle';
  static const String category = 'category';
  static const String selectStatus = 'select_status';
  static const String statusDraft = 'status_draft';
  static const String draftJobs = 'draft_jobs';
  static const String noDraftJobsYet = 'no_draft_jobs_yet';
  static const String searchDraftJobsHint = 'search_draft_jobs_hint';
  static const String publishedJobCannotBeDraft = 'published_job_cannot_be_draft';
  static const String statusInactive = 'status_inactive';
  static const String pleaseSelectCity = 'please_select_city';
  static const String pleaseSelectTehsil = 'please_select_tehsil';
  static const String pleaseSelectValidCityLocality =
      'please_select_valid_city_locality';
  static const String maxSalaryGreaterThanMin = 'max_salary_greater_than_min';
  static const String jobCreatedSuccess = 'job_created_success';
  static const String jobUpdatedSuccess = 'job_updated_success';
  static const String jobStatusMismatch = 'job_status_mismatch';
  static const String jobStatusUnconfirmed = 'job_status_unconfirmed';

  // Help & Support extras
  static const String callUs = 'call_us';
  static const String call = 'call';
  static const String emailUs = 'email_us';
  static const String faqTitle = 'faq_title';
  static const String ticketSubjectHint = 'ticket_subject_hint';
  static const String ticketMessage = 'ticket_message';
  static const String ticketMessageHint = 'ticket_message_hint';
  static const String ticketSubmittedSuccess = 'ticket_submitted_success';
  static const String faqPostJobQ = 'faq_post_job_q';
  static const String faqPostJobA = 'faq_post_job_a';
  static const String faqVerificationQ = 'faq_verification_q';
  static const String faqVerificationA = 'faq_verification_a';
  static const String faqContactCandidateQ = 'faq_contact_candidate_q';
  static const String faqContactCandidateA = 'faq_contact_candidate_a';
  static const String faqEditJobQ = 'faq_edit_job_q';
  static const String faqEditJobA = 'faq_edit_job_a';
  static const String faqChangeLanguageQ = 'faq_change_language_q';
  static const String faqChangeLanguageA = 'faq_change_language_a';

  // Saved candidates extras
  static const String noSavedCandidatesYet = 'no_saved_candidates_yet';
  static const String savedCandidatesEmptySubtitle =
      'saved_candidates_empty_subtitle';

  // Subscription extras
  static const String daysLeft = 'days_left';
  static const String done = 'done';
  static const String chooseAPlan = 'choose_a_plan';
  static const String unlockPremiumFeatures = 'unlock_premium_features';
  static const String activePlan = 'active_plan';
  static const String noActivePlan = 'no_active_plan';
  static const String noSubscriptionPlans = 'no_subscription_plans';
  static const String staticPageEmpty = 'static_page_empty';
  static const String subscribeToPostJobs = 'subscribe_to_post_jobs';
  static const String jobPostsLabel = 'job_posts_label';
  static const String resumeViewsLabel = 'resume_views_label';
  static const String featuredJobsLabel = 'featured_jobs_label';
  static const String buyNow = 'buy_now';
  static const String currentActivePlan = 'current_active_plan';
  static const String notAvailable = 'not_available';
  static const String premium = 'candidate_premium_badge';
  static const String premiumFirst = 'candidate_premium_first';
  static const String expiresOn = 'expires_on';
  static const String appliedAutomatically = 'applied_automatically';
  static const String subscriptionFallback = 'subscription_fallback';
  static const String planBenefits = 'plan_benefits';
  static const String planBenefitsForYou = 'plan_benefits_for_you';
  static const String planDetails = 'plan_details';
  static const String viewPlanDetails = 'view_plan_details';
  static const String whatsIncluded = 'whats_included';
  static const String moreBenefits = 'more_benefits';
  static const String noBenefitsListed = 'no_benefits_listed';
  static const String planDuration = 'plan_duration';
  static const String allFilter = 'all_filter';
  static const String reviewFilter = 'review_filter';
  static const String searchCandidatesHint = 'search_candidates_hint';

  // Status labels (shared)
  static const String statusPending = 'status_pending';
  static const String statusHired = 'status_hired';
  static const String statusInterview = 'status_interview';
  static const String statusPublished = 'status_published';
  static const String statusSelected = 'status_selected';

  // Job request / candidate detail sections
  static const String preferences = 'preferences';
  static const String preference = 'preference';
  static const String additionalInformation = 'additional_information';
  static const String yearsExperienceCount = 'years_experience_count';
  static const String experiencePrefValue = 'experience_pref_value';
  static const String dateOfBirth = 'date_of_birth';
  static const String updatedAt = 'updated_at';
  static const String experienceYears = 'experience_years';
  static const String createdAt = 'created_at';
  static const String contact = 'contact';
  static const String updateStatus = 'update_status';
  static const String appliedFor = 'applied_for';
  static const String candidateProfile = 'candidate_profile';
  static const String userFallback = 'user_fallback';
  static const String updatedPrefix = 'updated_prefix';
  static const String jobMarkedActive = 'job_marked_active';
  static const String jobMarkedInactive = 'job_marked_inactive';
  static const String planPurchasedTitle = 'plan_purchased_title';
  static const String planPurchasedMessage = 'plan_purchased_message';
  static const String paymentNotCompleted = 'payment_not_completed';

  // UX clarity — Employer intro & guidance
  static const String employerIntroHeading = 'employer_intro_heading';
  static const String employerIntroDescription = 'employer_intro_description';
  static const String employerIntroBenefitProfileTitle =
      'employer_intro_benefit_profile_title';
  static const String employerIntroBenefitProfileDesc =
      'employer_intro_benefit_profile_desc';
  static const String employerIntroBenefitPostTitle =
      'employer_intro_benefit_post_title';
  static const String employerIntroBenefitPostDesc =
      'employer_intro_benefit_post_desc';
  static const String employerIntroBenefitReachTitle =
      'employer_intro_benefit_reach_title';
  static const String employerIntroBenefitReachDesc =
      'employer_intro_benefit_reach_desc';
  static const String employerIntroBenefitFindTitle =
      'employer_intro_benefit_find_title';
  static const String employerIntroBenefitFindDesc =
      'employer_intro_benefit_find_desc';
  static const String employerIntroBenefitManageJobsTitle =
      'employer_intro_benefit_manage_jobs_title';
  static const String employerIntroBenefitManageJobsDesc =
      'employer_intro_benefit_manage_jobs_desc';
  static const String employerIntroBenefitManageAppsTitle =
      'employer_intro_benefit_manage_apps_title';
  static const String employerIntroBenefitManageAppsDesc =
      'employer_intro_benefit_manage_apps_desc';
  static const String employerIntroHowItWorks = 'employer_intro_how_it_works';
  static const String employerIntroStepRegisterTitle =
      'employer_intro_step_register_title';
  static const String employerIntroStepRegisterDesc =
      'employer_intro_step_register_desc';
  static const String employerIntroStepCompanyTitle =
      'employer_intro_step_company_title';
  static const String employerIntroStepCompanyDesc =
      'employer_intro_step_company_desc';
  static const String employerIntroStepPostTitle =
      'employer_intro_step_post_title';
  static const String employerIntroStepPostDesc =
      'employer_intro_step_post_desc';
  static const String employerIntroStepReceiveTitle =
      'employer_intro_step_receive_title';
  static const String employerIntroStepReceiveDesc =
      'employer_intro_step_receive_desc';
  static const String employerIntroStepReviewTitle =
      'employer_intro_step_review_title';
  static const String employerIntroStepReviewDesc =
      'employer_intro_step_review_desc';
  static const String employerIntroStepHireTitle =
      'employer_intro_step_hire_title';
  static const String employerIntroStepHireDesc =
      'employer_intro_step_hire_desc';
  static const String employerIntroRegisterCta = 'employer_intro_register_cta';
  static const String employerIntroLoginCta = 'employer_intro_login_cta';

  static const String employerRegisterTitle = 'employer_register_title';
  static const String employerRegisterSubtitle = 'employer_register_subtitle';
  static const String employerDashboardWelcome = 'employer_dashboard_welcome';
  static const String employerDashboardSubtitle = 'employer_dashboard_subtitle';
  static const String employerSectionPostJob = 'employer_section_post_job';
  static const String employerSectionPostJobDesc =
      'employer_section_post_job_desc';
  static const String employerSectionMyJobs = 'employer_section_my_jobs';
  static const String employerSectionMyJobsDesc =
      'employer_section_my_jobs_desc';
  static const String employerSectionApplications =
      'employer_section_applications';
  static const String employerSectionApplicationsDesc =
      'employer_section_applications_desc';
  static const String employerSectionCandidates = 'employer_section_candidates';
  static const String employerSectionCandidatesDesc =
      'employer_section_candidates_desc';
  static const String employerSectionProfile = 'employer_section_profile';
  static const String employerSectionProfileDesc =
      'employer_section_profile_desc';

  static const String emptyNoJobsPostedTitle = 'empty_no_jobs_posted_title';
  static const String emptyNoJobsPostedMsg = 'empty_no_jobs_posted_msg';
  static const String emptyNoApplicationsTitle = 'empty_no_applications_title';
  static const String emptyNoApplicationsMsg = 'empty_no_applications_msg';
  static const String emptyIncompleteEmployerProfileTitle =
      'empty_incomplete_employer_profile_title';
  static const String emptyIncompleteEmployerProfileMsg =
      'empty_incomplete_employer_profile_msg';
  static const String emptyCompleteProfileCta = 'empty_complete_profile_cta';
  static const String postJobCta = 'post_job_cta';

  static const String createJobOpportunityTitle = 'create_job_opportunity_title';
  static const String createJobOpportunityDesc = 'create_job_opportunity_desc';
  static const String fieldHelperJobTitle = 'field_helper_job_title';
  static const String fieldHelperJobDescription = 'field_helper_job_description';
  static const String fieldHelperRequiredSkills = 'field_helper_required_skills';
  static const String fieldHelperExperience = 'field_helper_experience';
  static const String fieldHelperSalary = 'field_helper_salary';
  static const String fieldHelperJobLocation = 'field_helper_job_location';
  static const String fieldHelperJobType = 'field_helper_job_type';
  static const String fieldHelperQualification = 'field_helper_qualification';
  static const String fieldHelperOtherRequirements =
      'field_helper_other_requirements';
  static const String fieldHelperCompanyName = 'field_helper_company_name';
  static const String fieldHelperCompanyLocation =
      'field_helper_company_location';
  static const String fieldHelperCompanyDetails = 'field_helper_company_details';
  static const String companyRegSubtitle = 'company_reg_subtitle';
  static const String candidatesIntro = 'candidates_intro';
  static const String notificationsIntro = 'notifications_intro';
  static const String searchJobsIntro = 'search_jobs_intro';

  // Dialogs / labels (localization sweep)
  static const String duplicateJobDialogTitle = 'duplicate_job_dialog_title';
  static const String duplicateJobDialogMessage = 'duplicate_job_dialog_message';
  static const String deleteJobDialogMessage = 'delete_job_dialog_message';
  static const String deleteAction = 'delete_action';
  static const String jobDeletedSuccess = 'job_deleted_success';
  static const String jobDuplicatedSuccess = 'job_duplicated_success';
  static const String jobDuplicatedSuccessLong = 'job_duplicated_success_long';
  static const String candidateMovedUnderReview = 'candidate_moved_under_review';
  static const String candidateHiredSuccess = 'candidate_hired_success';
  static const String justNow = 'just_now';
  static const String timeMinutesAgo = 'time_minutes_ago';
  static const String timeHoursAgo = 'time_hours_ago';
  static const String timeDaysAgo = 'time_days_ago';
  static const String timeWeeksAgo = 'time_weeks_ago';
  static const String timeMonthsAgo = 'time_months_ago';
  static const String timeYearsAgo = 'time_years_ago';
  static const String notSpecified = 'not_specified';
  static const String upToSalaryMonth = 'up_to_salary_month';
  static const String upToAmount = 'up_to_amount';
  static const String salaryPlusMonth = 'salary_plus_month';
  static const String salaryRangeMonth = 'salary_range_month';
  static const String basicInformation = 'basic_information';
  static const String verificationDocuments = 'verification_documents';
  static const String businessTypeHint = 'business_type_hint';
  static const String industryCategoryHint = 'industry_category_hint';
  static const String hrPhoneNumber = 'hr_phone_number';
  static const String hrNameHint = 'hr_name_hint';
  static const String hrEmailHint = 'hr_email_hint';
  static const String gstHint = 'gst_hint';
  static const String cropCompanyLogo = 'crop_company_logo';
  static const String cropCompanyPhoto = 'crop_company_photo';
  static const String cropProfilePhoto = 'crop_profile_photo';
  static const String checkStatus = 'check_status';
  static const String writeReasonHere = 'write_reason_here';
  static const String searchActiveJobsHint = 'search_active_jobs_hint';
  static const String searchInactiveJobsHint = 'search_inactive_jobs_hint';
  static const String searchJobRequestsHint = 'search_job_requests_hint';
  static const String searchHiredHint = 'search_hired_hint';
  static const String searchResultsCount = 'search_results_count';
  static const String tryDifferentKeyword = 'try_different_keyword';
}
