# Dynamic API Configuration Guide

## Overview

Your project now has a fully dynamic API configuration system that allows you to change the base URL at runtime without modifying code.

### Architecture

#### 1. **ApiConfig** (`lib/app/data/api_config.dart`)
- Singleton class that manages the dynamic base URL
- Can be initialized with a custom base URL
- Provides constants for all API endpoints

#### 2. **ApiService** (`lib/app/data/api_service.dart`)
- Uses ApiConfig for all API calls
- Supports GET, POST, PUT, DELETE, and Multipart POST requests
- Handles response validation and error handling

#### 3. **AuthController** (`lib/app/controllers/auth_controller.dart`)
- Implements the send-otp API call using the dynamic configuration
- Handles navigation after successful OTP request

---

## Configuration

### Default Base URL
```dart
http://ohoenokri.com/api/v1
```

### Changing Base URL at Runtime  

**In any controller or service:**

```dart
final ApiConfig apiConfig = ApiConfig();
apiConfig.setBaseUrl('http://your-new-url:8000/api/v1');
```

**In AppBindings or main.dart for initial setup:**

```dart
void main() {
  final apiConfig = ApiConfig();
  apiConfig.init(baseUrl: 'http://your-base-url:8000/api/v1');
  runApp(const MyApp());
}
```

---

## API Endpoints

Available endpoints defined in `ApiConfig`:

```dart
static const String sendOtpEndpoint = '/auth/mobile/send-otp';
static const String verifyOtpEndpoint = '/auth/mobile/verify-otp';
static const String loginEndpoint = '/auth/mobile/login';
static const String registerEndpoint = '/auth/mobile/register';
```

---

## Usage Examples

### 1. Send OTP (Multipart POST)

**Automatically called when user taps "Get OTP" button:**

```dart
// In LoginView:
AppButton(
  text: 'get_otp'.tr,
  isLoading: controller.isLoading.value,
  onPressed: () => controller.sendOtp(isRegister: false),
),
```

**In AuthController:**

```dart
void _callSendOtpApi(String phoneNum, bool isRegister) async {
  final response = await _apiService.postMultipart(
    ApiConfig.sendOtpEndpoint,
    fields: {
      'mobile': phoneNum,
    },
  );
  
  // Handle response
  if (response['success'] == true) {
    // Navigate to OTP verification
  }
}
```

### 2. Regular POST Request

```dart
final response = await _apiService.post(
  '/auth/mobile/login',
  body: {
    'mobile': '9825802580',
    'otp': '1337',
  },
);
```

### 3. GET Request

```dart
final response = await _apiService.get('/user/profile');
```

### 4. PUT Request

```dart
final response = await _apiService.put(
  '/user/profile',
  body: {
    'name': 'Anjali',
    'email': 'anjali@example.com',
  },
);
```

### 5. DELETE Request

```dart
await _apiService.delete('/user/account');
```

---

## API Response Format

Your API responds with this format:

```json
{
  "success": true,
  "message": "OTP sent successfully.",
  "data": {
    "mobile": "+919825802580",
    "mobile_masked": "+91 ******580",
    "is_registered": false,
    "expires_in": 300,
    "otp": "1337"
  },
  "meta": {}
}
```

**In your controller, handle it like:**

```dart
if (response != null && response['success'] == true) {
  final otpData = response['data'];
  final mobile = otpData['mobile'];
  final expiresIn = otpData['expires_in'];
  // Use the data
}
```

---

## Error Handling

The ApiService automatically handles common HTTP errors:

```dart
- 401: Unauthorized
- 403: Forbidden
- 404: Not Found
- 500: Server Error
```

**In your controller, catch errors:**

```dart
try {
  final response = await _apiService.postMultipart(endpoint, fields: fields);
  // Handle success
} catch (e) {
  Get.snackbar('Error', 'Error message: $e');
}
```

---

## Adding New Endpoints

### Step 1: Add endpoint constant in `ApiConfig`

```dart
class ApiConfig {
  static const String updateProfileEndpoint = '/user/update-profile';
  static const String getJobsEndpoint = '/jobs/list';
}
```

### Step 2: Use in your controller

```dart
final response = await _apiService.post(
  ApiConfig.updateProfileEndpoint,
  body: userData,
);
```

---

## Headers

Default headers automatically added to all requests:

```dart
{
  'Content-Type': 'application/json',
  'Accept': 'application/json',
}
```

**To add custom headers (like Authorization):**

Edit `_getHeaders()` in `ApiService`:

```dart
Map<String, String> _getHeaders() {
  return {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
    'Authorization': 'Bearer $token', // Add custom header
  };
}
```

---

## Mobile Number Format

- Store phone number **without +91 prefix**
- Example: `9825802580` (10 digits)
- The API will add +91 prefix in response

---

## Testing Different Base URLs

To test with different servers:

```dart
// Production
apiConfig.setBaseUrl('http://ohoenokri.com/api/v1');

// Development
apiConfig.setBaseUrl('http://10.0.2.2:8000/api/v1');

// Testing
apiConfig.setBaseUrl('http://your-test-server:8000/api/v1');
```

---

## Key Files Modified

1. **[lib/app/data/api_config.dart](lib/app/data/api_config.dart)** - NEW: Dynamic configuration
2. **[lib/app/data/api_service.dart](lib/app/data/api_service.dart)** - Updated: Uses dynamic baseURL + multipart method
3. **[lib/app/controllers/auth_controller.dart](lib/app/controllers/auth_controller.dart)** - Updated: Now calls actual API

---

## Summary

✅ Dynamic base URL configuration  
✅ Centralized API endpoints  
✅ Multipart POST support for send-otp  
✅ Error handling  
✅ Easy to extend with new endpoints  
✅ All API calls now dynamic - no hardcoding needed
