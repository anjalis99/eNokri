# Push Notifications - Backend Implementation Guide

## Overview
This guide shows how to send push notifications to your Flutter app from your backend.

---

## 1. Node.js / Express Backend

### Setup
```bash
npm install firebase-admin
```

### Initialize Firebase Admin
```javascript
const admin = require('firebase-admin');
const serviceAccount = require('./path/to/serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
});

const messaging = admin.messaging();
```

### Send to Single User
```javascript
async function sendNotificationToUser(userFcmToken, title, body) {
  try {
    const message = {
      notification: {
        title: title,
        body: body,
      },
      token: userFcmToken,
    };

    const response = await messaging.send(message);
    console.log('Notification sent successfully:', response);
    return response;
  } catch (error) {
    console.error('Error sending notification:', error);
  }
}

// Usage
await sendNotificationToUser('USER_FCM_TOKEN', 'New Job', 'Check this opportunity');
```

### Send with Custom Data
```javascript
async function sendNotificationWithData(userFcmToken, jobId) {
  const message = {
    notification: {
      title: 'New Job Available',
      body: 'Senior Developer position',
      sound: 'default',
    },
    data: {
      jobId: jobId,
      category: 'premium',
      priority: 'high',
    },
    token: userFcmToken,
  };

  return await messaging.send(message);
}
```

### Send to Topic
```javascript
async function sendToTopic(topic, title, body) {
  const message = {
    notification: {
      title: title,
      body: body,
    },
    topic: topic, // 'deals', 'new_jobs', 'announcements', etc.
  };

  return await messaging.send(message);
}

// Usage
await sendToTopic('deals', 'Special Offer', '50% off premium features');
```

### Send Batch Notifications
```javascript
async function sendBatchNotifications(userTokens, title, body) {
  const message = {
    notification: {
      title: title,
      body: body,
    },
  };

  const response = await messaging.sendMulticast({
    ...message,
    tokens: userTokens, // Array of FCM tokens
  });

  console.log(`${response.successCount} messages sent successfully`);
  return response;
}
```

### Express Endpoint Example
```javascript
const express = require('express');
const app = express();

app.post('/api/send-notification', async (req, res) => {
  const { userId, title, body, jobId } = req.body;

  try {
    // 1. Get user's FCM token from database
    const user = await User.findById(userId);
    
    if (!user || !user.fcmToken) {
      return res.status(404).json({ error: 'User or FCM token not found' });
    }

    // 2. Send notification
    const message = {
      notification: {
        title: title,
        body: body,
      },
      data: {
        jobId: jobId || '',
      },
      token: user.fcmToken,
    };

    const response = await messaging.send(message);
    
    res.json({
      success: true,
      messageId: response,
    });
  } catch (error) {
    res.status(500).json({
      success: false,
      error: error.message,
    });
  }
});

app.listen(3000, () => {
  console.log('Server running on port 3000');
});
```

---

## 2. Python Backend

### Setup
```bash
pip install firebase-admin
```

### Initialize Firebase Admin
```python
import firebase_admin
from firebase_admin import credentials
from firebase_admin import messaging

cred = credentials.Certificate('./path/to/serviceAccountKey.json')
firebase_admin.initialize_app(cred)
```

### Send to Single User
```python
def send_notification(fcm_token, title, body):
    message = messaging.Message(
        notification=messaging.Notification(
            title=title,
            body=body,
        ),
        token=fcm_token,
    )
    
    response = messaging.send(message)
    print(f'Successfully sent message: {response}')
    return response
```

### Send with Data
```python
def send_notification_with_data(fcm_token, title, body, job_id):
    message = messaging.Message(
        notification=messaging.Notification(
            title=title,
            body=body,
        ),
        data={
            'jobId': job_id,
            'category': 'premium',
            'priority': 'high',
        },
        token=fcm_token,
    )
    
    return messaging.send(message)
```

### Send to Topic
```python
def send_to_topic(topic, title, body):
    message = messaging.Message(
        notification=messaging.Notification(
            title=title,
            body=body,
        ),
        topic=topic,
    )
    
    return messaging.send(message)

# Usage
send_to_topic('deals', 'Special Offer', '50% discount')
```

### Send Batch
```python
def send_batch_notifications(tokens, title, body):
    messages = [
        messaging.Message(
            notification=messaging.Notification(
                title=title,
                body=body,
            ),
            token=token,
        )
        for token in tokens
    ]
    
    response = messaging.send_all(messages)
    print(f'{response.success_count} messages sent successfully')
    return response
```

### Flask Example
```python
from flask import Flask, request, jsonify

app = Flask(__name__)

@app.route('/api/send-notification', methods=['POST'])
def send_notification_endpoint():
    data = request.json
    user_id = data.get('userId')
    title = data.get('title')
    body = data.get('body')
    job_id = data.get('jobId')
    
    try:
        # 1. Get user's FCM token from database
        user = User.query.get(user_id)
        
        if not user or not user.fcm_token:
            return jsonify({'error': 'User or token not found'}), 404
        
        # 2. Send notification
        message = messaging.Message(
            notification=messaging.Notification(
                title=title,
                body=body,
            ),
            data={
                'jobId': job_id,
            },
            token=user.fcm_token,
        )
        
        response = messaging.send(message)
        
        return jsonify({
            'success': True,
            'messageId': response,
        })
    except Exception as e:
        return jsonify({
            'success': False,
            'error': str(e),
        }), 500

if __name__ == '__main__':
    app.run(debug=True, port=5000)
```

---

## 3. REST API (No SDK)

### Send Notification via cURL
```bash
curl -X POST "https://fcm.googleapis.com/fcm/send" \
  -H "Content-Type: application/json" \
  -H "Authorization: key=YOUR_SERVER_API_KEY" \
  -d '{
    "to": "FCM_TOKEN_HERE",
    "notification": {
      "title": "New Job Available",
      "body": "Senior Developer position",
      "sound": "default",
      "icon": "@mipmap/ic_launcher"
    },
    "data": {
      "jobId": "12345",
      "category": "premium"
    }
  }'
```

### Send to Topic
```bash
curl -X POST "https://fcm.googleapis.com/fcm/send" \
  -H "Content-Type: application/json" \
  -H "Authorization: key=YOUR_SERVER_API_KEY" \
  -d '{
    "to": "/topics/deals",
    "notification": {
      "title": "Special Offer",
      "body": "50% off this weekend"
    }
  }'
```

### Send Multicast (Multiple Users)
```bash
curl -X POST "https://fcm.googleapis.com/fcm/send" \
  -H "Content-Type: application/json" \
  -H "Authorization: key=YOUR_SERVER_API_KEY" \
  -d '{
    "registration_ids": ["token1", "token2", "token3"],
    "notification": {
      "title": "Announcement",
      "body": "Important update"
    }
  }'
```

---

## 4. Database Schema

### User Table (MongoDB/Mongoose)
```javascript
const userSchema = new mongoose.Schema({
  _id: mongoose.Schema.Types.ObjectId,
  email: String,
  name: String,
  fcmToken: String, // Store FCM token here
  fcmTokens: [String], // If user has multiple devices
  platform: String, // 'android' or 'ios'
  notificationsEnabled: {
    type: Boolean,
    default: true,
  },
  subscribedTopics: [String], // ['deals', 'new_jobs']
  updatedAt: Date,
});

// Update FCM token when user logs in
userSchema.methods.updateFcmToken = async function(token, platform) {
  this.fcmToken = token;
  this.platform = platform;
  this.updatedAt = new Date();
  return await this.save();
};
```

### User Table (SQL/PostgreSQL)
```sql
CREATE TABLE users (
  id SERIAL PRIMARY KEY,
  email VARCHAR(255) UNIQUE,
  name VARCHAR(255),
  fcm_token TEXT,
  platform VARCHAR(50), -- 'android' or 'ios'
  notifications_enabled BOOLEAN DEFAULT TRUE,
  token_updated_at TIMESTAMP,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE user_topic_subscriptions (
  id SERIAL PRIMARY KEY,
  user_id INT REFERENCES users(id),
  topic VARCHAR(100),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(user_id, topic)
);
```

---

## 5. API Integration Checklist

### Server Setup
- [ ] Firebase Admin SDK installed and configured
- [ ] Service Account Key obtained from Firebase Console
- [ ] Endpoint created for sending notifications
- [ ] FCM tokens stored in database
- [ ] Token refresh handler implemented

### Notification Sending
- [ ] Test notification sent successfully
- [ ] Foreground notification works
- [ ] Background notification works
- [ ] Topic-based notifications work
- [ ] Error handling implemented

### Production Ready
- [ ] Rate limiting added
- [ ] Input validation implemented
- [ ] Logging and monitoring in place
- [ ] Scheduled notifications working
- [ ] Fallback mechanisms ready

---

## 6. Common Scenarios

### Scenario 1: New Job Posted
```javascript
async function notifyNewJob(jobId, jobTitle, category) {
  // 1. Get all subscribed users
  const users = await User.find({
    subscribedTopics: category,
    notificationsEnabled: true,
  });

  // 2. Send notification
  for (const user of users) {
    await sendNotificationWithData(
      user.fcmToken,
      'New ' + category,
      jobTitle,
      jobId
    );
  }
}
```

### Scenario 2: Order Status Update
```javascript
async function notifyOrderUpdate(orderId, userId, status) {
  const user = await User.findById(userId);
  
  const statusMessages = {
    'confirmed': 'Your order has been confirmed',
    'shipped': 'Your order is on the way',
    'delivered': 'Your order has been delivered',
  };

  await sendNotificationWithData(
    user.fcmToken,
    'Order Update',
    statusMessages[status],
    orderId
  );
}
```

### Scenario 3: Broadcast Announcement
```javascript
async function broadcastAnnouncement(title, body) {
  // Send to all users subscribed to announcements topic
  await sendToTopic('announcements', title, body);
}
```

---

## 7. Debugging

### Check Firebase Cloud Messaging API
```bash
# Enable it in Google Cloud Console
gcloud services enable messaging.googleapis.com
```

### Verify Server API Key
```bash
gcloud projects describe YOUR_PROJECT_ID
```

### Test Sending via Google Cloud Console
1. Go to Firebase Console → Cloud Messaging
2. Click "Send your first message"
3. Enter notification details
4. Select "Send to a device"
5. Paste FCM token
6. Click "Send"

### View Message Delivery
- Firebase Console → Cloud Messaging → All campaigns
- Check delivery status and errors

---

## 8. Error Handling

### Common Errors

| Error | Cause | Solution |
|-------|-------|----------|
| InvalidRegistration | Invalid FCM token | Request new token from app |
| MismatchedSender | Wrong API key | Check server API key |
| MessageRateExceeded | Too many requests | Add rate limiting |
| InternalError | Firebase service issue | Retry with exponential backoff |

### Retry Logic (Node.js)
```javascript
async function sendWithRetry(message, maxRetries = 3) {
  for (let i = 0; i < maxRetries; i++) {
    try {
      return await messaging.send(message);
    } catch (error) {
      if (i === maxRetries - 1) throw error;
      
      // Wait before retry (exponential backoff)
      const delay = Math.pow(2, i) * 1000;
      await new Promise(resolve => setTimeout(resolve, delay));
    }
  }
}
```

---

## 📚 Resources

- [Firebase Cloud Messaging Docs](https://firebase.google.com/docs/cloud-messaging)
- [Firebase Admin SDK](https://firebase.google.com/docs/admin/setup)
- [FCM Message Format](https://firebase.google.com/docs/cloud-messaging/manage-tokens)
- [Error Codes](https://firebase.google.com/docs/cloud-messaging/admin/errors)

---

**Last Updated**: June 2026 | **Version**: 1.0.0
