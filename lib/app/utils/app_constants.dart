import '../constants/app_assets.dart';

/// App-wide constants
class AppConstants {
  // Private constructor to prevent instantiation
  AppConstants._();

  // App Info
  static const String appName = 'OhoEnokri';
  static const String appVersion = '1.0.0';
  static const String appBuildNumber = '1';

  // API Configuration
  static const String apiBaseUrl = 'https://ohoenokri.com';
  static const String apiTimeout = '30'; // seconds
  static const String apiVersion = 'v1';

  // API Endpoints
  static const String endpointUsers = '/users';
  static const String endpointLogin = '/auth/login';
  static const String endpointRegister = '/auth/register';
  static const String endpointProfile = '/user/profile';
  static const String endpointLogout = '/auth/logout';

  // Storage Keys (for GetStorage)
  static const String keyTheme = 'isDarkTheme';
  static const String keyAuthToken = 'authToken';
  static const String keyUserId = 'userId';
  static const String keyUserEmail = 'userEmail';
  static const String keyFirstLaunch = 'isFirstLaunch';
  static const String keyLocale = 'locale';

  // Validation
  static const int minPasswordLength = 8;
  static const int maxPasswordLength = 50;
  static const int minNameLength = 2;
  static const int maxNameLength = 50;
  static const int minEmailLength = 5;
  static const int maxEmailLength = 100;

  // Pagination
  static const int defaultPageSize = 20;
  static const int defaultPage = 1;

  // Durations
  static const Duration shortDuration = Duration(milliseconds: 300);
  static const Duration mediumDuration = Duration(milliseconds: 500);
  static const Duration longDuration = Duration(seconds: 1);
  static const Duration toastDuration = Duration(seconds: 2);
  static const Duration snackBarDuration = Duration(seconds: 3);

  // Images & Assets
  static const String assetDefaultAvatar = 'assets/images/default_avatar.png';
  static const String assetAppLogo = AppAssets.logo;
  static const String assetPlaceholder = 'assets/images/placeholder.png';

  // Error Messages
  static const String errorNoInternet = 'No internet connection';
  static const String errorServerError = 'Server error occurred';
  static const String errorTimeout = 'Request timeout';
  static const String errorUnauthorized = 'Unauthorized access';
  static const String errorForbidden = 'Access forbidden';
  static const String errorNotFound = 'Resource not found';
  static const String errorInvalidEmail = 'Please enter a valid email';
  static const String errorInvalidPassword = 'Password is invalid';
  static const String errorPasswordMismatch = 'Passwords do not match';
  static const String errorEmptyField = 'This field cannot be empty';
  static const String errorSomethingWentWrong = 'Something went wrong';

  // Success Messages
  static const String successLoginMessage = 'Logged in successfully';
  static const String successRegistrationMessage = 'Registration successful';
  static const String successLogoutMessage = 'Logged out successfully';
  static const String successProfileUpdated = 'Profile updated successfully';
  static const String successDataSaved = 'Data saved successfully';
  static const String successDataDeleted = 'Data deleted successfully';

  // Empty States
  static const String emptyListMessage = 'No data available';
  static const String emptySearchMessage = 'No results found';
  static const String emptyFavoritesMessage = 'No favorites yet';

  // Regex Patterns
  static const String emailPattern =
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$';
  static const String phonePattern =
      r'^[+]?[(]?[0-9]{3}[)]?[-\s.]?[0-9]{3}[-\s.]?[0-9]{4,6}$';
  static const String urlPattern =
      r'https?:\/\/(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)';

  // Numeric Constants
  static const double defaultPaddingSmall = 8.0;
  static const double defaultPaddingMedium = 16.0;
  static const double defaultPaddingLarge = 24.0;

  static const double defaultBorderRadius = 8.0;
  static const double defaultBorderRadiusLarge = 16.0;

  static const double defaultElevation = 4.0;
  static const double defaultElevationSmall = 2.0;
  static const double defaultElevationLarge = 8.0;

  // Locale Settings
  static const String localeEn = 'en';
  static const String localeEs = 'es';
  static const String localeFr = 'fr';
  static const String localeAr = 'ar';

  // Feature Flags
  static const bool enableLogging = true;
  static const bool enableAnalytics = false;
  static const bool enableCrashReporting = false;

  // Network
  static const int networkTimeoutSeconds = 30;
  static const int maxRetries = 3;
  static const Duration retryDelay = Duration(seconds: 2);
}
