// ignore_for_file: constant_identifier_names

class AppConstants {
  AppConstants._();

  static const String appName = 'OhoEnokri Employer';
  static const String appVersion = '1.0.2';
  static const String appTagline = 'Recruit Fast. Recruit Smart.';

  // Timeouts (ms)
  static const int connectionTimeout = 30000;
  static const int receiveTimeout = 30000;

  // OTP
  static const int otpLength = 4;
  static const int otpResendSeconds = 60;

  // Pagination
  static const int pageSize = 20;

  // File limits
  static const int maxImageSizeMB = 5;
  static const int maxDocSizeMB = 10;

  // Date formats
  static const String dateFormat = 'dd MMM yyyy';
  static const String dateTimeFormat = 'dd MMM yyyy, hh:mm a';

  // Phone
  static const String phonePrefix = '+91';
  static const int phoneLength = 10;

  // Job Types
  static const List<String> jobTypes = ['Full-time', 'Part-time', 'Contract', 'Internship', 'Freelance'];

  // Experience levels
  static const List<String> experienceLevels = [
    'Fresher',
    '0-1 Year',
    '1-3 Years',
    '3-5 Years',
    '5-10 Years',
    '10+ Years',
  ];

  // Qualification levels
  static const List<String> qualifications = [
    '10th Pass',
    '12th Pass',
    'Diploma',
    'ITI',
    'Graduate',
    'Post Graduate',
    'PhD',
  ];

  // Candidate status
  static const String statusApplied = 'applied';
  static const String statusShortlisted = 'shortlisted';
  static const String statusRejected = 'rejected';
  static const String statusUnderReview = 'under_review';
  static const String statusInterview = 'interview';

  // Job status
  static const String jobActive = 'active';
  static const String jobPaused = 'paused';
  static const String jobClosed = 'closed';
  static const String jobDraft = 'draft';
}
