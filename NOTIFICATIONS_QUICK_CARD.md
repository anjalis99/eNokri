# 🔔 Push Notifications - Quick Reference Card

## ⚡ Start Using Now

### Get Token
```dart
String? token = PushNotificationService.getToken();
```

### Subscribe to Topic
```dart
await PushNotificationService.subscribeToTopic('deals');
```

### Unsubscribe
```dart
await PushNotificationService.unsubscribeFromTopic('deals');
```

---

## 🧪 Test Immediately

1. **Run App**
   ```bash
   flutter run
   ```

2. **Copy FCM Token from Console**
   ```
   📌 FCM Token: [YOUR_TOKEN]
   ```

3. **Go to Firebase Console**
   - https://console.firebase.google.com/
   - Project: oho-enokri
   - Cloud Messaging → Send Message

4. **Send Test**
   - Title: "Test"
   - Body: "Hello"
   - Paste your token
   - Click Send

5. **Verify**
   - See notification on phone
   - Tap to open app

---

## 🛠️ Backend Setup

### Node.js
```bash
npm install firebase-admin
```

```javascript
const admin = require('firebase-admin');
admin.initializeApp({
  credential: admin.credential.cert(require('./serviceAccountKey.json')),
});

const msg = {
  notification: { title: 'Hello', body: 'Test' },
  token: fcmToken,
};
await admin.messaging().send(msg);
```

### Python
```bash
pip install firebase-admin
```

```python
import firebase_admin
from firebase_admin import messaging

firebase_admin.initialize_app(credential)
message = messaging.Message(
  notification=messaging.Notification('Hello', 'Test'),
  token=fcm_token
)
messaging.send(message)
```

### REST API
```bash
curl -X POST "https://fcm.googleapis.com/fcm/send" \
  -H "Authorization: key=YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{
    "to": "FCM_TOKEN",
    "notification": {
      "title": "Hello",
      "body": "Test"
    }
  }'
```

---

## 🎯 Topics

Pre-configured topics ready to use:
- `deals` - Special offers
- `new_jobs` - Job postings
- `announcements` - Important news
- `alerts` - Urgent messages

### Send to Topic
```javascript
// Node.js
await admin.messaging().send({
  notification: { title: 'Deal', body: 'Save 50%' },
  topic: 'deals',
});
```

```python
# Python
messaging.send(messaging.Message(
  notification=messaging.Notification('Deal', 'Save 50%'),
  topic='deals'
))
```

---

## 🔍 Check Status

### Token is null?
```dart
// Check internet
// Restart app
// Run: flutter clean && flutter pub get
```

### Notifications not showing?
```dart
final perm = await FirebaseMessaging.instance.requestPermission();
print('Permission: ${perm.authorizationStatus}');
```

### Background not working?
- Check AndroidManifest.xml has POST_NOTIFICATIONS
- Verify google-services.json exists
- Check logcat for errors

---

## 📱 What Works

| Feature | Status |
|---------|--------|
| Single user | ✅ |
| Topics | ✅ |
| Multicast | ✅ |
| Foreground | ✅ |
| Background | ✅ |
| Android | ✅ |
| iOS | ✅ |
| Data payload | ✅ |
| Custom tap handling | ✅ |

---

## 🚀 Files Changed

1. `pubspec.yaml` - Added 3 dependencies
2. `lib/main.dart` - Added initialization
3. `lib/app/services/push_notification_service.dart` - New (main service)
4. `lib/app/services/firebase_options.dart` - New (config)
5. `android/app/src/main/AndroidManifest.xml` - Updated permissions

---

## 📖 Documentation

- **PUSH_NOTIFICATIONS_SETUP.md** - Full setup guide
- **BACKEND_NOTIFICATIONS_GUIDE.md** - Server implementation
- **PUSH_NOTIFICATIONS_QUICK_REFERENCE.dart** - Code examples
- **PUSH_NOTIFICATIONS_COMPLETE.md** - Complete checklist

---

## 💡 Tips

1. Store FCM token in database when user logs in
2. Use topics for bulk messaging
3. Test with Firebase Console first
4. Monitor delivery in Firebase Console
5. Implement retry logic in backend

---

## 🎓 Learn More

- [Firebase Docs](https://firebase.google.com/docs/cloud-messaging)
- [Admin SDK](https://firebase.google.com/docs/admin/setup)
- [Flutter Firebase](https://firebase.flutter.dev/)

---

## ✅ You're Ready!

Everything is setup. Just:
1. Test with Firebase Console
2. Implement backend sending
3. Store user tokens in database
4. Send notifications 🚀

---

**Version**: 1.0 | **Updated**: June 2026 | **Status**: ✅ Ready
