// Quick Reference: Using Push Notifications in Your App

// ============================================
// 1. GET FCM TOKEN (For sending notifications to this user)
// ============================================

String? token = PushNotificationService.getToken();
print('User FCM Token: $token');

// Or from a controller:
class MyController extends GetxController {
  @override
  void onInit() {
    super.onInit();
    String? fcmToken = PushNotificationService.getToken();
    // Send this token to your backend API
    _sendTokenToBackend(fcmToken);
  }
}

// ============================================
// 2. SUBSCRIBE TO TOPIC (Group notifications)
// ============================================

// Subscribe user to a topic for bulk notifications
await PushNotificationService.subscribeToTopic('deals');
await PushNotificationService.subscribeToTopic('new_jobs');

// ============================================
// 3. UNSUBSCRIBE FROM TOPIC
// ============================================

await PushNotificationService.unsubscribeFromTopic('deals');

// ============================================
// 4. SEND NOTIFICATION FROM BACKEND (Node.js Example)
// ============================================

/*
const admin = require('firebase-admin');

// To single user
await admin.messaging().send({
  token: userFcmToken,
  notification: {
    title: 'New Job Available',
    body: 'Check this exciting opportunity'
  },
  data: {
    jobId: '12345',
    type: 'job_notification'
  }
});

// To topic (all subscribers)
await admin.messaging().send({
  topic: 'deals',
  notification: {
    title: 'Special Deal',
    body: 'Limited time offer'
  }
});
*/

// ============================================
// 5. SEND NOTIFICATION FROM BACKEND (Python Example)
// ============================================

/*
import firebase_admin
from firebase_admin import messaging

message = messaging.Message(
    notification=messaging.Notification(
        title='New Job',
        body='Check this position'
    ),
    token=user_fcm_token
)
response = messaging.send(message)
*/

// ============================================
// 6. SEND NOTIFICATION FROM BACKEND (REST API)
// ============================================

/*
curl -X POST "https://fcm.googleapis.com/fcm/send" \
  -H "Content-Type: application/json" \
  -H "Authorization: key=YOUR_SERVER_API_KEY" \
  -d '{
    "to": "FCM_TOKEN_HERE",
    "notification": {
      "title": "New Job",
      "body": "Check this opportunity",
      "sound": "default",
      "icon": "@mipmap/ic_launcher"
    },
    "data": {
      "jobId": "12345",
      "category": "premium"
    }
  }'
*/

// ============================================
// 7. HANDLE NOTIFICATION CLICK IN APP
// ============================================

// Update the _handleNotificationTap method in push_notification_service.dart
// to navigate based on notification data:

static void _handleNotificationTap(String? payload) {
  print('✋ Notification tapped with payload: $payload');
  
  if (payload != null && payload.isNotEmpty) {
    // Parse payload if it's JSON
    try {
      final data = jsonDecode(payload);
      
      if (data['type'] == 'job_notification') {
        Get.toNamed('/job-details', arguments: {'jobId': data['jobId']});
      } else if (data['type'] == 'order') {
        Get.toNamed('/order-details', arguments: {'orderId': data['orderId']});
      }
    } catch (e) {
      // Default action
      Get.toNamed('/notifications');
    }
  }
}

// ============================================
// 8. SHOW CUSTOM LOCAL NOTIFICATION (Manual)
// ============================================

await PushNotificationService.showNotification(
  RemoteMessage(
    notification: RemoteNotification(
      title: 'Custom Title',
      body: 'Custom Body'
    )
  )
);

// ============================================
// 9. STORE FCM TOKEN IN DATABASE
// ============================================

class UserService extends GetxService {
  Future<void> initUser() async {
    String? fcmToken = PushNotificationService.getToken();
    
    // Save to backend
    await apiService.post('/user/fcm-token', {
      'token': fcmToken,
      'platform': GetPlatform.isAndroid ? 'android' : 'ios'
    });
  }
}

// ============================================
// 10. LISTEN TO TOKEN CHANGES (in notification_service.dart)
// ============================================

// Already implemented in _getFCMToken()
// The code listens to token refresh and updates backend:
_firebaseMessaging.onTokenRefresh.listen((newToken) {
  print('🔄 FCM Token refreshed: $newToken');
  // Send new token to backend
  _sendTokenToBackend(newToken);
});

// ============================================
// 11. SETTINGS SCREEN - ENABLE/DISABLE NOTIFICATIONS
// ============================================

class SettingsController extends GetxController {
  RxBool notificationsEnabled = true.obs;
  
  void toggleNotifications(bool value) async {
    notificationsEnabled.value = value;
    
    if (value) {
      // Re-enable notifications
      final settings = await FirebaseMessaging.instance.requestPermission();
      print('Permissions: ${settings.authorizationStatus}');
    } else {
      // User disabled - they can't be re-enabled programmatically
      // The user must enable in system settings
    }
  }
}

// ============================================
// 12. NOTIFICATION STATISTICS/TRACKING
// ============================================

// Create a model to track notifications
class NotificationLog {
  final String id;
  final String title;
  final String body;
  final DateTime receivedAt;
  final DateTime? openedAt;
  final Map<String, dynamic> data;
  
  NotificationLog({
    required this.id,
    required this.title,
    required this.body,
    required this.receivedAt,
    this.openedAt,
    required this.data,
  });
}

// Log in notification service
static Future<void> _logNotification(RemoteMessage message) async {
  final log = NotificationLog(
    id: message.messageId ?? '',
    title: message.notification?.title ?? '',
    body: message.notification?.body ?? '',
    receivedAt: DateTime.now(),
    data: message.data,
  );
  
  // Save to local database or send to analytics
}

// ============================================
// 13. IMPORTANT: PERMISSIONS
// ============================================

// Android 13+: POST_NOTIFICATIONS permission is requested automatically
// iOS: APNs certificate must be configured in Firebase Console
// 
// To check current permission status:
import 'package:permission_handler/permission_handler.dart';

final status = await Permission.notification.request();
print('Notification permission: $status');

// ============================================
// DEBUGGING CHECKLIST
// ============================================

/*
✅ firebase_core & firebase_messaging in pubspec.yaml
✅ google-services.json in android/app/
✅ POST_NOTIFICATIONS permission in AndroidManifest.xml
✅ PushNotificationService initialized in main.dart
✅ FCM token logged in console
✅ Firebase Cloud Messaging API enabled in Google Cloud
✅ Test notification sent from Firebase Console
✅ Background message handler is top-level function
✅ Local notifications plugin initialized
✅ Foreground notification shows with sound
✅ Background notification shows in tray
✅ Notification tap navigates correctly
*/
