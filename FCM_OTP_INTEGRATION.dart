// Example: How to Send FCM Token with OTP Verification
// Add this to your OTP verification screen/controller

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'PUSH_NOTIFICATIONS_QUICK_REFERENCE.dart';

class OTPVerificationController extends GetxController {
  final RxString otpCode = ''.obs;
  final RxBool isVerifying = false.obs;

  /// After OTP is verified, send FCM token to backend
  Future<void> verifyOTP() async {
    try {
      isVerifying.value = true;

      // 1. Verify OTP with your backend
      // final response = await ApiService().post('/verify-otp', {
      //   'otp': otpCode.value,
      //   'phone': phoneNumber,
      // });

      // 2. Once OTP is verified, send FCM token
      await PushNotificationService.sendFCMTokenWithOTP(otpCode.value);

      // 3. Navigate to home or next screen
      Get.offAllNamed('/home');

      Get.snackbar('Success', 'OTP verified and FCM token sent');
    } catch (e) {
      Get.snackbar('Error', 'Failed to verify OTP: $e');
    } finally {
      isVerifying.value = false;
    }
  }
}

// ============================================
// UI Example
// ============================================

class OTPVerificationView extends GetView<OTPVerificationController> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verify OTP')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // OTP input field
            TextField(
              onChanged: (value) => controller.otpCode.value = value,
              decoration: InputDecoration(
                hintText: 'Enter 6-digit OTP',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),

            // Verify button
            Obx(
              () => ElevatedButton(
                onPressed: controller.isVerifying.value
                    ? null
                    : controller.verifyOTP,
                child: controller.isVerifying.value
                    ? const CircularProgressIndicator()
                    : const Text('Verify OTP & Send FCM Token'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================
// What Happens When You Call It
// ============================================

/*
1. When app starts:
   - Firebase initializes
   - Asks for notification permissions
   - Gets FCM Token automatically
   - Prints token in console like:
   
   ════════════════════════════════════════════════════
   🔑 FCM TOKEN (Firebase Cloud Messaging)
   ════════════════════════════════════════════════════
   TOKEN: dsfklj3k4l3j4l234j234j234j234j
   ════════════════════════════════════════════════════
   Copy this token to test in Firebase Console
   ════════════════════════════════════════════════════

2. User enters OTP and clicks verify:
   - Sends OTP to backend for verification
   - If verified, calls: PushNotificationService.sendFCMTokenWithOTP(otp)
   - This sends FCM token to your backend with OTP
   - Backend stores token with user account
   
3. Backend can now:
   - Send notifications to this user
   - Store token in database
   - Use token for future messaging

4. Token refresh:
   - If token refreshes, automatically sends new token to backend
   - Keeps user account updated with latest token
*/

// ============================================
// Backend Integration (Node.js Example)
// ============================================

/*
// POST /user/register-fcm
app.post('/user/register-fcm', async (req, res) => {
  const { fcm_token, otp, platform } = req.body;

  try {
    // 1. Verify OTP
    const user = await User.findOne({ otp, otp_expires: { $gt: Date.now() } });
    if (!user) {
      return res.status(400).json({ error: 'Invalid OTP' });
    }

    // 2. Store FCM token
    user.fcm_token = fcm_token;
    user.platform = platform;
    user.otp = null; // Clear OTP
    user.otp_verified = true;
    await user.save();

    // 3. Send welcome notification
    await admin.messaging().send({
      notification: {
        title: 'Welcome!',
        body: 'Your account is now active',
      },
      token: fcm_token,
    });

    res.json({
      success: true,
      message: 'OTP verified and FCM token saved',
      user: {
        id: user._id,
        email: user.email,
        fcm_token: user.fcm_token,
      },
    });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});

// POST /user/update-fcm-token (for token refresh)
app.post('/user/update-fcm-token', async (req, res) => {
  const { fcm_token, user_id } = req.body;

  try {
    const user = await User.findByIdAndUpdate(
      user_id,
      { fcm_token },
      { new: true }
    );

    res.json({
      success: true,
      message: 'FCM token updated',
      fcm_token: user.fcm_token,
    });
  } catch (error) {
    res.status(500).json({ error: error.message });
  }
});
*/

// ============================================
// Console Output Flow
// ============================================

/*
When app starts, you'll see in console:

🔥 Initializing Firebase...
✅ Firebase initialized
(Local notifications initialized)
(Permissions requested)

════════════════════════════════════════════════════
🔑 FCM TOKEN (Firebase Cloud Messaging)
════════════════════════════════════════════════════
TOKEN: YOUR_ACTUAL_TOKEN_HERE
════════════════════════════════════════════════════
Copy this token to test in Firebase Console
════════════════════════════════════════════════════

✅ Push notifications initialized

Then when you verify OTP:
📤 Sending FCM token to backend...
Token: YOUR_ACTUAL_TOKEN_HERE
OTP: 123456
✅ FCM token sent successfully

If token refreshes:
🔄 FCM Token refreshed: NEW_TOKEN_HERE
📤 Sending refreshed FCM token to backend...
*/
