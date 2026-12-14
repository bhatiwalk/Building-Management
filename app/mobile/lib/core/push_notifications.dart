import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' as foundation;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'app_session.dart';

/// Channel that shows up in the Android notification shade.
const String kNotificationChannelId = 'sadguru_notifications';

final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();
Future<bool>? _initFuture;

/// Background message handler (app in background/terminated on
/// Android). Must be a top-level function.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await _initLocalOnly();
  await _showLocal(
    message.notification?.title ?? 'Sadguru Building',
    message.notification?.body ?? '',
  );
}

Future<void> _createChannel() async {
  final android = _local.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  await android?.createNotificationChannel(
    const AndroidNotificationChannel(
      kNotificationChannelId,
      'Building notifications',
      description: 'Rent, complaints, notices and approvals',
      importance: Importance.high,
    ),
  );
}

Future<void> _initLocalOnly() async {
  try {
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
    );
    await _createChannel();
  } catch (_) {
    // Local notifications are best-effort (e.g. desktop/web builds).
  }
}

Future<void> _showLocal(String title, String body) async {
  try {
    await _local.show(
      id: DateTime.now().millisecondsSinceEpoch % 100000,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          kNotificationChannelId,
          'Building notifications',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  } catch (_) {
    // Best-effort only.
  }
}

/// Starts Firebase push + local notifications. Runs at most once; the
/// same future is shared by every caller so app startup never blocks
/// on the notification permission dialog.
///
/// Safe when Firebase is not configured yet (no google-services.json):
/// returns false and the in-app notification bell keeps working.
Future<bool> initPushNotifications() => _initFuture ??= _initPush();

Future<bool> _initPush() async {
  try {
    await Firebase.initializeApp();
  } catch (_) {
    return false;
  }

  try {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    await _initLocalOnly();

    final messaging = FirebaseMessaging.instance;
    final permission = await messaging.requestPermission(alert: true, badge: true, sound: true);
    if (foundation.kDebugMode) {
      foundation.debugPrint('[push] permission: ${permission.authorizationStatus}');
    }

    FirebaseMessaging.onMessage.listen((message) {
      final notification = message.notification;
      if (notification != null) {
        _showLocal(
          notification.title ?? 'Sadguru Building',
          notification.body ?? '',
        );
      }
    });
    // ignore: deprecated_member_use
    FirebaseMessaging.instance.onTokenRefresh.listen((_) => registerPushToken());

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      if (foundation.kDebugMode) {
        foundation.debugPrint('[push] tapped: ${message.data['type'] ?? ''}');
      }
    });
  } catch (_) {
    // Push is best-effort; the in-app shade still works.
  }
  return true;
}

/// Sends this device's FCM token to the server so event pushes can
/// reach this login. Call after login and on app start when signed in.
Future<void> registerPushToken() async {
  if (!await initPushNotifications()) return;
  try {
    // ignore: deprecated_member_use
    final fcmToken = await FirebaseMessaging.instance.getToken();
    final sessionToken = await AppSession.store.readToken();
    if (fcmToken == null || sessionToken == null) return;
    await AppSession.api.post(
      '/api/notifications/device-token',
      token: sessionToken,
      body: <String, dynamic>{'token': fcmToken, 'platform': 'android'},
    );
    if (foundation.kDebugMode) {
      foundation.debugPrint('[push] token registered (${fcmToken.length} chars)');
    }
  } catch (error) {
    if (foundation.kDebugMode) {
      foundation.debugPrint('[push] token registration failed: $error');
    }
    // Best-effort; retried on next app start / login.
  }
}
