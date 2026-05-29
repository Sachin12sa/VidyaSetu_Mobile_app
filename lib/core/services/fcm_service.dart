import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import '../api/api_client.dart';

// ── Background handler — must be top-level function ─────────────────────────
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Firebase is already initialised by the platform plugin at this point.
  // We don't need to do anything here — the OS will show the notification
  // automatically when the app is in the background/terminated.
  debugPrint('[FCM] Background message: ${message.messageId}');
}

/// Singleton service that owns all Firebase Messaging integration.
///
/// Usage:
///   await FcmService.instance.init(client);  // call once after login
///   FcmService.instance.dispose();           // call on logout
class FcmService {
  FcmService._();
  static final FcmService instance = FcmService._();

  ApiClient? _client;
  GlobalKey<NavigatorState>? _navigatorKey;

  // In-app foreground notification overlay callback
  void Function(String title, String body, String? type)? _onForeground;

  // ── Public API ───────────────────────────────────────────────────────────

  /// Call once after the user logs in and VSScope is ready.
  Future<void> init(
    ApiClient client, {
    GlobalKey<NavigatorState>? navigatorKey,
    void Function(String title, String body, String? type)? onForeground,
  }) async {
    _client       = client;
    _navigatorKey = navigatorKey;
    _onForeground = onForeground;

    // Register background handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // Request notification permission (iOS + Android 13+)
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert:      true,
      badge:      true,
      sound:      true,
      provisional: false,
    );

    final status = settings.authorizationStatus;
    debugPrint('[FCM] Permission: $status');

    if (status == AuthorizationStatus.denied) return; // user said no

    // Get + upload token
    await _uploadToken();

    // Refresh token listener
    FirebaseMessaging.instance.onTokenRefresh.listen(_upload);

    // Foreground message listener
    FirebaseMessaging.onMessage.listen(_handleForeground);

    // Notification tap while app is in background (resumed)
    FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);

    // Notification tap that launched the app from terminated state
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) _handleTap(initial);
  }

  /// Call on logout to clear listeners
  void dispose() {
    _client       = null;
    _navigatorKey = null;
    _onForeground = null;
  }

  // ── Private helpers ──────────────────────────────────────────────────────

  Future<void> _uploadToken() async {
    final token = await FirebaseMessaging.instance.getToken();
    if (token != null) await _upload(token);
  }

  Future<void> _upload(String token) async {
    debugPrint('[FCM] Token: ${token.substring(0, 20)}…');
    await _client?.updateFcmToken(token);
  }

  void _handleForeground(RemoteMessage message) {
    debugPrint('[FCM] Foreground: ${message.notification?.title}');
    final title = message.notification?.title ?? 'New notification';
    final body  = message.notification?.body  ?? '';
    final type  = message.data['type'] as String?;

    if (_onForeground != null) {
      _onForeground!(title, body, type);
    }
  }

  void _handleTap(RemoteMessage message) {
    debugPrint('[FCM] Tapped: ${message.data}');
    final type = message.data['type'] as String?;
    _navigateByType(type);
  }

  void _navigateByType(String? type) {
    final nav = _navigatorKey?.currentState;
    if (nav == null) return;

    // Map notification type → route name (home_shell tab ID)
    switch (type) {
      case 'notice':
      case 'announcement':
        nav.pushNamed('/notices');
        break;
      case 'fee':
      case 'fee_reminder':
        nav.pushNamed('/fees');
        break;
      case 'homework':
        nav.pushNamed('/homework');
        break;
      case 'exam':
      case 'result':
        nav.pushNamed('/exams');
        break;
      case 'attendance':
        nav.pushNamed('/attendance');
        break;
      case 'leave':
        nav.pushNamed('/leave');
        break;
      default:
        nav.pushNamed('/notifications');
    }
  }
}
