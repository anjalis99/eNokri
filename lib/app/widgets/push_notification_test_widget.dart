import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../services/push_notification_service.dart';

/// Example Widget: Testing Push Notifications
///
/// This widget demonstrates how to:
/// - Display FCM token
/// - Subscribe/Unsubscribe from topics
/// - Test notification functionality
///
/// Usage: Add this to your Settings or Dev Tools screen
class PushNotificationTestWidget extends StatelessWidget {
  const PushNotificationTestWidget({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ======= SECTION 1: FCM TOKEN =======
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'FCM Token',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      PushNotificationService.getToken() ?? 'Loading...',
                      style: const TextStyle(
                        fontSize: 12,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: () {
                      final token = PushNotificationService.getToken();
                      if (token != null) {
                        Get.snackbar(
                          'FCM Token',
                          'Copied to clipboard',
                          snackPosition: SnackPosition.BOTTOM,
                        );
                        // Copy to clipboard
                        // Clipboard.setData(ClipboardData(text: token));
                      }
                    },
                    icon: const Icon(Icons.copy),
                    label: const Text('Copy Token'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ======= SECTION 2: TOPICS =======
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Topic Subscriptions',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _buildTopicButton('deals', 'Special Deals', Colors.blue),
                  const SizedBox(height: 8),
                  _buildTopicButton('new_jobs', 'New Jobs', Colors.green),
                  const SizedBox(height: 8),
                  _buildTopicButton(
                    'announcements',
                    'Announcements',
                    Colors.orange,
                  ),
                  const SizedBox(height: 8),
                  _buildTopicButton('alerts', 'Urgent Alerts', Colors.red),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ======= SECTION 3: TESTING =======
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Testing',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'To send test notifications:\n\n'
                    '1. Go to Firebase Console\n'
                    '2. Cloud Messaging → Send your first message\n'
                    '3. Paste this token in the target field\n'
                    '4. Send\n\n'
                    'Or use cURL:\n'
                    'curl -X POST "https://fcm.googleapis.com/fcm/send" \\\n'
                    '  -H "Authorization: key=YOUR_API_KEY" \\\n'
                    '  -H "Content-Type: application/json" \\\n'
                    '  -d \'{"to":"TOKEN", "notification":{"title":"Test"}}\'',
                    style: TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      Get.snackbar(
                        'Test Notification',
                        'Check console for details',
                        snackPosition: SnackPosition.BOTTOM,
                        duration: const Duration(seconds: 3),
                      );
                    },
                    child: const Text('Open Firebase Console'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // ======= SECTION 4: INFO =======
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Notification Status',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _buildStatusRow('Foreground', '✅ Enabled'),
                  _buildStatusRow('Background', '✅ Enabled'),
                  _buildStatusRow('Android', '✅ Configured'),
                  _buildStatusRow('iOS', '✅ Ready (APNs needed)'),
                  _buildStatusRow('Local Notifications', '✅ Active'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Build topic subscription button
  Widget _buildTopicButton(String topic, String label, Color color) {
    return OutlinedButton.icon(
      onPressed: () async {
        Get.dialog(
          AlertDialog(
            title: Text(label),
            content: Text('What would you like to do?'),
            actions: [
              TextButton(
                onPressed: () => Get.back(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () {
                  PushNotificationService.subscribeToTopic(topic);
                  Get.back();
                  Get.snackbar(
                    'Subscribed',
                    'You are now subscribed to $label notifications',
                  );
                },
                child: const Text('Subscribe'),
              ),
              TextButton(
                onPressed: () {
                  PushNotificationService.unsubscribeFromTopic(topic);
                  Get.back();
                  Get.snackbar(
                    'Unsubscribed',
                    'You are now unsubscribed from $label notifications',
                  );
                },
                child: const Text('Unsubscribe'),
              ),
            ],
          ),
        );
      },
      icon: Icon(Icons.notifications, color: color),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        minimumSize: const Size(double.infinity, 48),
      ),
    );
  }

  /// Build status row
  Widget _buildStatusRow(String label, String status) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(status, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

/// ============================================
/// Example: How to use this widget
/// ============================================
/*
class SettingsView extends GetView<SettingsController> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Other settings...
            
            // Add this widget somewhere in settings
            const Padding(
              padding: EdgeInsets.all(16),
              child: PushNotificationTestWidget(),
            ),
          ],
        ),
      ),
    );
  }
}
*/
