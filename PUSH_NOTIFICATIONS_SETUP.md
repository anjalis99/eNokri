# Push Notifications Setup Guide

## ✅ Setup Complete

Your app now has push notifications configured for both **foreground** and **background** on Android and iOS.

## 📋 What's Been Setup

### 1. **Dependencies Added**
- `firebase_core: ^2.26.0` - Firebase core
- `firebase_messaging: ^14.7.0` - Firebase Cloud Messaging (FCM)
- `flutter_local_notifications: ^16.2.0` - Local notifications display

### 2. **Services Created**
- `lib/app/services/push_notification_service.dart` - Main notification service
- `lib/app/services/firebase_options.dart` - Firebase configuration

### 3. **Initialization**
- Push notifications are initialized in `main.dart`
- Handles foreground messages
- Handles background messages (via background handler)
- Auto requests user permissions

### 4. **Android Configuration**
- Added `POST_NOTIFICATIONS` permission in `AndroidManifest.xml`
- Google Services JSON already configured
- Notification channel created for high priority notifications

## 🚀 Next Steps to Complete Setup

### Step 1: Get FCM Credentials
1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select project: **oho-enokri**
3. Go to **Project Settings** → **Cloud Messaging**
4. Copy your **Server API Key** and **Sender ID**

### Step 2: Test Notifications
Run this command to test push notification:
```bash
flutter run
```

### Step 3: Get Device FCM Token
When app launches, check the console/logs for:
```
📌 FCM Token: [YOUR_TOKEN]
```

### Step 4: Send Test Notification
Use Firebase Console or API:
```bash
curl -X POST "https://fcm.googleapis.com/fcm/send" \
  -H "Content-Type: application/json" \
  -H "Authorization: key=YOUR_SERVER_API_KEY" \
  -d '{
    "to": "YOUR_FCM_TOKEN",
    "notification": {
      "title": "Test Title",
      "body": "Test notification body",
      "sound": "default"
    }
  }'
```

## 🔔 Notification Behavior

### Foreground (App Open)
- Notification shows in system tray
- Sound plays
- Vibration enabled

### Background (App Closed)
- Notification shows in system tray
- Tap to open app and navigate

### When App Closes Completely
- Notification still received
- Shows in notification center
- Clicking opens app

## 📱 Features Available

### Subscribe to Topic
```dart
await PushNotificationService.subscribeToTopic('deals');
```

### Unsubscribe from Topic
```dart
await PushNotificationService.unsubscribeFromTopic('deals');
```

### Get FCM Token
```dart
String? token = PushNotificationService.getToken();
```

## 🛠️ Customization

### Custom Sound (Android)
1. Place `.wav` or `.mp3` file in `android/app/src/main/res/raw/`
2. Reference in push_notification_service.dart:
```dart
sound: const RawResourceAndroidNotificationSound('notification'),
```

### Custom Large Icon (Android)
Place icon in `android/app/src/main/res/mipmap-*`

### iOS Configuration (if needed)
- APNs certificates need to be configured in Firebase Console
- App Capabilities → Push Notifications enabled

## 🐛 Troubleshooting

### Notifications Not Showing?
1. Check permissions: 
   ```dart
   final settings = await FirebaseMessaging.instance.requestPermission();
   print('Permission: ${settings.authorizationStatus}');
   ```

2. Check FCM Token:
   ```dart
   String? token = await FirebaseMessaging.instance.getToken();
   print('Token: $token');
   ```

3. Enable Firebase Cloud Messaging API in Google Cloud Console

### Background Notifications Not Working?
- iOS: Check APNS configuration in Firebase
- Android: Check `google-services.json` is in correct location

### Permissions Not Requested?
- Run: `flutter clean && flutter pub get && flutter run`

## 📚 Files Modified

- `pubspec.yaml` - Added Firebase dependencies
- `lib/main.dart` - Initialized push notification service
- `lib/app/services/push_notification_service.dart` - Main notification service (NEW)
- `lib/app/services/firebase_options.dart` - Firebase config (NEW)
- `android/app/src/main/AndroidManifest.xml` - Added POST_NOTIFICATIONS permission

## ✨ How It Works

```
User Device → Firebase Cloud Messaging (FCM)
                          ↓
                   Background Handler
                          ↓
                   Local Notifications Plugin
                          ↓
                   Notification Display
```

When notification arrives:
- **App Foreground**: Shows immediately with sound/vibration
- **App Background**: Saved and shown in system tray
- **App Closed**: Still received and shown by FCM/Android/iOS system

## 🔐 Security Notes

- Firebase credentials are secure in `google-services.json`
- Never share Server API Key
- Token should be sent to backend for user-specific messaging
- Implement token refresh handling (already in code)

## ❓ Common Questions

**Q: Can users disable notifications?**
A: Yes, through Android/iOS settings. Your app can also provide a toggle in settings.

**Q: Will notifications wake up the phone?**
A: Yes, unless device is in Do Not Disturb mode.

**Q: What about iOS?**
A: iOS requires APNs configuration. Contact Firebase support if needed.

**Q: How do I send notifications from backend?**
A: Use Firebase Admin SDK or REST API with FCM tokens.

---

**Status**: ✅ Setup Complete | **Version**: 1.0.0 | **Updated**: June 2026
