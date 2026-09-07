import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../network/api_client.dart';
import '../network/api_constants.dart';

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Only initialize if Firebase was already set up (i.e. google-services.json exists)
  if (Firebase.apps.isNotEmpty) {
    debugPrint("Handling a background message: ${message.messageId}");
  }
}

class PushNotificationService {
  static final PushNotificationService _instance = PushNotificationService._internal();
  factory PushNotificationService() => _instance;
  PushNotificationService._internal();

  static bool _firebaseAvailable = false;

  Future<void> initialize() async {
    try {
      // If already initialized, skip
      if (Firebase.apps.isNotEmpty) {
        _firebaseAvailable = true;
      } else {
        await Firebase.initializeApp();
        _firebaseAvailable = true;
      }
    } catch (e) {
      // google-services.json is missing or Firebase is misconfigured.
      // The app runs without push notifications – WebSocket in-app alerts still work.
      debugPrint("⚠️ Firebase not configured (google-services.json missing). "
          "Push notifications are disabled. Error: $e");
      _firebaseAvailable = false;
      return;
    }

    try {
      final FirebaseMessaging fcm = FirebaseMessaging.instance;

      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      final NotificationSettings settings = await fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        debugPrint('✅ FCM permission granted');
        final String? token = await fcm.getToken();
        if (token != null) {
          debugPrint('FCM Token: $token');
          await _sendTokenToBackend(token);
        }
      } else {
        debugPrint('ℹ️ FCM permission not granted by user');
      }

      // Listen to token refreshes
      fcm.onTokenRefresh.listen(_sendTokenToBackend);

      // Foreground message handling
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('📩 Foreground FCM message received');
        if (message.notification != null) {
          debugPrint('Notification: ${message.notification?.title}');
        }
      });
    } catch (e) {
      debugPrint("Error setting up FCM listeners: $e");
    }
  }

  Future<void> _sendTokenToBackend(String token) async {
    try {
      await ApiClient().dio.put(
        '/profiles/me/fcm-token',
        data: {'fcm_token': token},
      );
    } catch (e) {
      debugPrint("Failed to send FCM token to backend: $e");
    }
  }
}
