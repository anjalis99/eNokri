# Dynamic API Setup - Quick Reference

## ✅ What's Been Set Up

### 1. ApiConfig Service
**File:** `lib/app/data/api_config.dart`

```dart
// Default Base URL
http://ohoenokri.com/api/v1

// Change dynamically anytime
ApiConfig().setBaseUrl('http://new-url:8000/api/v1');
```

### 2. Updated ApiService
**File:** `lib/app/data/api_service.dart`

New method for multipart requests:
```dart
postMultipart(endpoint, fields: {'mobile': '9825802580'})
```

### 3. Updated AuthController
**File:** `lib/app/controllers/auth_controller.dart`

Now calls the actual API with proper error handling when user taps "Get OTP"

---

## 🎯 Send OTP Flow

1. **User enters 10-digit mobile number** in LoginView
2. **User taps "Get OTP" button**
3. **AuthController.sendOtp()** is called
4. **API Call Made:**
   - Method: POST (Multipart)
   - Endpoint: `/auth/mobile/send-otp`
   - Field: `mobile: '9825802580'`
5. **Response Handled:**
   - Success: Show message, navigate to OTP screen
   - Error: Show error message

---

## 📋 Response Example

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
  }
}
```

---

## 🔧 Common Tasks

### Change Base URL
```dart
ApiConfig().setBaseUrl('http://192.168.1.50:8000/api/v1');
```

### Add New Endpoint
```dart
// In ApiConfig
static const String newEndpoint = '/auth/new-api';

// In Controller
final response = await _apiService.post(ApiConfig.newEndpoint, body: data);
```

### Make API Call
```dart
// POST
_apiService.post(endpoint, body: data)

// GET
_apiService.get(endpoint)

// Multipart POST
_apiService.postMultipart(endpoint, fields: {'key': 'value'})
```

---

## 🎁 Headers (Automatic)
```
'Content-Type': 'application/json'
'Accept': 'application/json'
```

---

## 📱 Mobile Format
**Store as:** `9825802580` (10 digits, no +91)  
**API returns:** `+919825802580` (with country code)

---

## ⚠️ Error Handling
All errors caught and shown as snackbars:
- No internet connection
- API errors (401, 404, 500, etc.)
- Network timeouts

---

## 📚 Full Documentation
See `API_SETUP_GUIDE.md` for detailed documentation with examples.
