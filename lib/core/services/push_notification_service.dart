import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../supabase/supabase_service.dart';

const _socialChannelId = 'indie_frequency_social';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) await Firebase.initializeApp();
    // Notification payloads are displayed by Android while backgrounded.
    // Data-only messages need a local notification instead.
    if (message.notification == null) {
      await PushNotificationService.instance.showBackgroundDataMessage(message);
    }
  } catch (error) {
    debugPrint('FCM background message could not be handled: $error');
  }
}

class PushNotificationService {
  PushNotificationService._();

  static final instance = PushNotificationService._();

  static const _storedTokenKey = 'push_registered_fcm_token';
  static const _storedUserIdKey = 'push_registered_user_id';

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final ValueNotifier<bool> hasUnreadSocialNotifications = ValueNotifier(false);

  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<String>? _tokenRefreshSubscription;
  StreamSubscription<dynamic>? _authSubscription;
  bool _initializing = false;
  bool _initialized = false;
  bool _localNotificationsInitialized = false;
  bool _registeringToken = false;
  void Function(Map<String, dynamic> data)? _notificationTapHandler;

  void setNotificationTapHandler(
    void Function(Map<String, dynamic> data) handler,
  ) {
    _notificationTapHandler = handler;
  }

  Future<void> initialize() async {
    if (_initialized || _initializing || kIsWeb) return;
    if (defaultTargetPlatform != TargetPlatform.android) return;
    _initializing = true;
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      await _initializeLocalNotifications();

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);

      _foregroundSubscription ??= FirebaseMessaging.onMessage.listen(
        (message) {
          unawaited(_showRemoteMessage(message));
          unawaited(refreshUnreadNotifications());
        },
        onError: (Object error, StackTrace stackTrace) {
          debugPrint('FCM foreground listener failed: $error');
        },
      );
      _openedSubscription ??= FirebaseMessaging.onMessageOpenedApp.listen(
        (message) => unawaited(_handleRemoteMessageTap(message)),
        onError: (Object error, StackTrace stackTrace) {
          debugPrint('FCM notification-open listener failed: $error');
        },
      );
      _tokenRefreshSubscription ??= FirebaseMessaging.instance.onTokenRefresh
          .listen(
            (token) => unawaited(_syncDeviceToken(token)),
            onError: (Object error, StackTrace stackTrace) {
              debugPrint('FCM token refresh listener failed: $error');
            },
          );

      final client = SupabaseService.client;
      if (client != null) {
        _authSubscription ??= client.auth.onAuthStateChange.listen(
          (state) {
            if (state.session?.user != null) {
              unawaited(_syncDeviceToken());
              unawaited(refreshUnreadNotifications());
            } else {
              hasUnreadSocialNotifications.value = false;
            }
          },
          onError: (Object error, StackTrace stackTrace) {
            debugPrint('Push auth listener failed: $error');
          },
        );
        if (SupabaseService.currentUser != null) {
          unawaited(_syncDeviceToken());
        }
      }
      await refreshUnreadNotifications();

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        unawaited(_handleRemoteMessageTap(initialMessage));
      }
      final launchDetails = await _localNotifications
          .getNotificationAppLaunchDetails();
      final launchPayload = launchDetails?.notificationResponse?.payload;
      if (launchDetails?.didNotificationLaunchApp == true &&
          launchPayload != null) {
        _handlePayloadTap(launchPayload);
      }
      _initialized = true;
    } catch (error) {
      debugPrint('Push notifications could not be initialized: $error');
    } finally {
      _initializing = false;
    }
  }

  Future<void> _initializeLocalNotifications() async {
    if (_localNotificationsInitialized) return;
    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null) _handlePayloadTap(payload);
      },
    );
    const channel = AndroidNotificationChannel(
      _socialChannelId,
      'Aktivitas Indie Frequency',
      description: 'Notifikasi pesan dan aktivitas sosial.',
      importance: Importance.max,
    );
    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
    _localNotificationsInitialized = true;
  }

  Future<void> showBackgroundDataMessage(RemoteMessage message) async {
    await _initializeLocalNotifications();
    await _showRemoteMessage(message);
  }

  Future<void> _showRemoteMessage(RemoteMessage message) async {
    await _initializeLocalNotifications();
    final title =
        message.notification?.title ??
        message.data['title']?.toString() ??
        'Indie Frequency';
    final body =
        message.notification?.body ??
        message.data['body']?.toString() ??
        'Ada aktivitas baru untukmu.';
    final payload = jsonEncode(message.data);
    final id =
        message.messageId?.hashCode ?? DateTime.now().microsecondsSinceEpoch;
    await _localNotifications.show(
      id: id & 0x7fffffff,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          _socialChannelId,
          'Aktivitas Indie Frequency',
          channelDescription: 'Notifikasi pesan dan aktivitas sosial.',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      payload: payload,
    );
  }

  Future<void> _handleRemoteMessageTap(RemoteMessage message) async {
    await _handleNotificationData(message.data);
  }

  void _handlePayloadTap(String payload) {
    try {
      final decoded = jsonDecode(payload);
      if (decoded is Map) {
        unawaited(_handleNotificationData(Map<String, dynamic>.from(decoded)));
      }
    } catch (error) {
      debugPrint('Notification payload could not be decoded: $error');
    }
  }

  Future<void> _handleNotificationData(Map<String, dynamic> data) async {
    final notificationId = data['notification_id']?.toString();
    if (notificationId != null && notificationId.isNotEmpty) {
      await markNotificationRead(notificationId);
    }
    _notificationTapHandler?.call(data);
  }

  Future<void> _syncDeviceToken([String? refreshedToken]) async {
    if (_registeringToken) return;
    final client = SupabaseService.client;
    final user = SupabaseService.currentUser;
    if (client == null || user == null) return;
    _registeringToken = true;
    try {
      final token =
          refreshedToken ?? await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return;
      final preferences = await SharedPreferences.getInstance();
      final previousToken = preferences.getString(_storedTokenKey);
      final previousUserId = preferences.getString(_storedUserIdKey);
      if (previousToken != null &&
          (previousToken != token || previousUserId != user.id)) {
        final oldUserId = previousUserId ?? user.id;
        await client
            .from('user_devices')
            .delete()
            .eq('user_id', oldUserId)
            .eq('fcm_token', previousToken);
      }

      final existing = await client
          .from('user_devices')
          .select('fcm_token')
          .eq('user_id', user.id)
          .eq('fcm_token', token)
          .limit(1);
      final device = {
        'user_id': user.id,
        'fcm_token': token,
        'platform': 'android',
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      };
      if (existing.isEmpty) {
        await client.from('user_devices').insert(device);
      } else {
        await client
            .from('user_devices')
            .update({'platform': 'android', 'updated_at': device['updated_at']})
            .eq('user_id', user.id)
            .eq('fcm_token', token);
      }
      await preferences.setString(_storedTokenKey, token);
      await preferences.setString(_storedUserIdKey, user.id);
    } catch (error) {
      debugPrint('FCM token could not be registered with Supabase: $error');
    } finally {
      _registeringToken = false;
    }
  }

  Future<void> unregisterCurrentDevice() async {
    final client = SupabaseService.client;
    final currentUser = SupabaseService.currentUser;
    if (client == null || currentUser == null) return;
    try {
      final preferences = await SharedPreferences.getInstance();
      final token =
          preferences.getString(_storedTokenKey) ??
          await FirebaseMessaging.instance.getToken();
      final registeredUserId =
          preferences.getString(_storedUserIdKey) ?? currentUser.id;
      if (token != null && token.isNotEmpty) {
        await client
            .from('user_devices')
            .delete()
            .eq('user_id', registeredUserId)
            .eq('fcm_token', token);
      }
      await preferences.remove(_storedTokenKey);
      await preferences.remove(_storedUserIdKey);
    } catch (error) {
      debugPrint('FCM device token could not be removed from Supabase: $error');
    }
  }

  Future<List<InAppNotification>> fetchNotifications() async {
    final client = SupabaseService.client;
    final user = SupabaseService.currentUser;
    if (client == null || user == null) return const [];
    try {
      final rows = await client
          .from('notifications')
          .select('*')
          .eq('user_id', user.id)
          .order('created_at', ascending: false)
          .limit(50);
      return rows
          .whereType<Map>()
          .map(
            (row) => InAppNotification.fromRow(Map<String, dynamic>.from(row)),
          )
          .toList(growable: false);
    } catch (error) {
      debugPrint('Social notifications could not be loaded: $error');
      return const [];
    }
  }

  Future<void> refreshUnreadNotifications() async {
    final client = SupabaseService.client;
    final user = SupabaseService.currentUser;
    if (client == null || user == null) {
      hasUnreadSocialNotifications.value = false;
      return;
    }
    try {
      final rows = await client
          .from('notifications')
          .select('id')
          .eq('user_id', user.id)
          .eq('is_read', false)
          .limit(1);
      hasUnreadSocialNotifications.value = rows.isNotEmpty;
    } catch (error) {
      hasUnreadSocialNotifications.value = false;
      debugPrint('Unread social notifications could not be checked: $error');
    }
  }

  Future<void> markNotificationRead(String id) async {
    final client = SupabaseService.client;
    final user = SupabaseService.currentUser;
    if (client == null || user == null || id.isEmpty) return;
    try {
      await client
          .from('notifications')
          .update({'is_read': true})
          .eq('id', id)
          .eq('user_id', user.id);
      await refreshUnreadNotifications();
    } catch (error) {
      debugPrint('Social notification could not be marked read: $error');
    }
  }

  Future<void> handleNotificationTap(Map<String, dynamic> data) =>
      _handleNotificationData(data);
}

@immutable
class InAppNotification {
  const InAppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
    required this.data,
  });

  final String id;
  final String title;
  final String body;
  final bool isRead;
  final DateTime? createdAt;
  final Map<String, dynamic> data;

  factory InAppNotification.fromRow(Map<String, dynamic> row) {
    final rawData = row['data'] ?? row['metadata'];
    final data = rawData is Map
        ? Map<String, dynamic>.from(rawData)
        : <String, dynamic>{};
    final route = row['route']?.toString();
    if (route != null && route.isNotEmpty) data['route'] = route;
    final type = row['type']?.toString().trim() ?? '';
    final title = row['title']?.toString().trim() ?? '';
    final body =
        row['body']?.toString().trim() ??
        row['message']?.toString().trim() ??
        row['content']?.toString().trim() ??
        '';
    return InAppNotification(
      id: row['id']?.toString() ?? '',
      title: title.isNotEmpty
          ? title
          : type.isNotEmpty
          ? type
          : 'Aktivitas baru',
      body: body,
      isRead: row['is_read'] == true,
      createdAt: DateTime.tryParse(row['created_at']?.toString() ?? ''),
      data: data,
    );
  }
}
