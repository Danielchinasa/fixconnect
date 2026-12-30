import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:fix_connect_mobile/app/app_config.dart';
import 'package:fix_connect_mobile/app/router/app_navigator.dart';
import 'package:fix_connect_mobile/app/router/route_names.dart';
import 'package:fix_connect_mobile/app/theme/app_colors.dart';
import 'package:fix_connect_mobile/core/di/injection_container.dart';
import 'package:fix_connect_mobile/core/notifications/notification_badge_controller.dart';
import 'package:fix_connect_mobile/features/bookings/data/datasources/booking_remote_datasource.dart';
import 'package:fix_connect_mobile/features/bookings/data/models/booking_model.dart';
import 'package:fix_connect_mobile/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/cubit/auth_cubit.dart';
import 'package:fix_connect_mobile/features/onboarding/auth/domain/entities/user_entity.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Handles Firebase initialization, permission requests, and FCM device token
/// registration with the FixConnect backend (`POST /notifications/device-token`).
class PushNotificationService {
  PushNotificationService._();

  static bool _initialized = false;
  static Map<String, dynamic>? _pendingTapData;
  static const _androidChannel = MethodChannel(
    'com.fixconnect/notifications',
  );

  /// Initializes Firebase for the active flavor and sets up listeners.
  static Future<void> initialize() async {
    if (_initialized) return;
    try {
      if (Platform.isIOS) {
        final iosOpts = _iosOptionsForFlavor();
        if (iosOpts != null) {
          await Firebase.initializeApp(options: iosOpts);
        } else {
          await Firebase.initializeApp();
        }
      } else {
        await Firebase.initializeApp();
      }
      _initialized = true;

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(alert: true, badge: true, sound: true);
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      messaging.onTokenRefresh.listen((token) {
        _sendTokenToBackend(token);
      });

      if (Platform.isAndroid) {
        _androidChannel.setMethodCallHandler((call) async {
          if (call.method == 'onNotificationTapped' && call.arguments is Map) {
            final data = Map<String, dynamic>.from(call.arguments as Map);
            await _handleNotificationTap(data);
          }
        });
        await _androidChannel.invokeMethod<void>('ensureChannel');
      }

      FirebaseMessaging.onMessage.listen((message) {
        if (kDebugMode) {
          debugPrint(
            '[FCM] Foreground message: ${message.notification?.title} - ${message.notification?.body}',
          );
        }
        if (Platform.isAndroid) {
          _showAndroidForegroundNotification(message);
        }
        NotificationBadgeController.instance.onNotificationType(
          message.data['type'] as String?,
        );
        _showForegroundBanner(message);
      });

      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        _handleNotificationTap(message.data);
      });

      final initialMessage = await messaging.getInitialMessage();
      if (initialMessage != null) {
        _pendingTapData = initialMessage.data;
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FCM] Initialization skipped/failed: $e');
      }
    }
  }

  static Future<void> _showAndroidForegroundNotification(
    RemoteMessage message,
  ) async {
    final title =
        message.notification?.title ?? message.data['title'] as String?;
    final body = message.notification?.body ?? message.data['body'] as String?;
    if ((title == null || title.isEmpty) && (body == null || body.isEmpty)) {
      return;
    }
    final bookingId =
        (message.data['bookingId'] ??
                message.data['booking_id'] ??
                message.data['referenceId'])
            ?.toString();
    final type = message.data['type']?.toString();
    try {
      await _androidChannel.invokeMethod<void>('showForegroundNotification', {
        'title': title ?? 'FixConnect',
        'body': body ?? '',
        'bookingId': bookingId ?? '',
        'type': type ?? '',
      });
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FCM] Failed to show Android foreground notification: $e');
      }
    }
  }

  /// Processes any pending notification tap captured during cold start.
  static Future<void> consumePendingTap() async {
    final data = _pendingTapData;
    _pendingTapData = null;
    if (data != null) {
      await _handleNotificationTap(data);
    }
  }

  /// Public helper for opening a booking/target screen from notification data.
  static Future<void> handleTapData(Map<String, dynamic> data) =>
      _handleNotificationTap(data);

  static Future<void> _handleNotificationTap(Map<String, dynamic> data) async {
    final nav = AppNavigator.navigatorKey.currentState;
    final context = AppNavigator.navigatorKey.currentContext;
    if (nav == null || context == null) {
      _pendingTapData = data;
      return;
    }

    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthAuthenticated) {
      _pendingTapData = data;
      return;
    }

    final isArtisan =
        AppConfig.isArtisan || authState.user?.role == UserRole.artisan;
    final bookingId =
        (data['bookingId'] ?? data['booking_id'] ?? data['referenceId'])
            ?.toString();
    final type = (data['type']?.toString() ?? '').toUpperCase();
    final bookingsTabIndex = isArtisan ? 0 : 2;

    if (bookingId != null && bookingId.isNotEmpty) {
      try {
        final ds = sl<BookingRemoteDataSource>();
        final list = isArtisan
            ? await ds.getArtisanBookings()
            : await ds.getMyBookings();
        BookingModel? match;
        for (final b in list) {
          if (b.id == bookingId) {
            match = b;
            break;
          }
        }
        if (match != null) {
          nav.pushNamedAndRemoveUntil(
            AppRoutes.home,
            (_) => false,
            arguments: bookingsTabIndex,
          );
          nav.pushNamed(AppRoutes.bookingDetail, arguments: match);
          return;
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('[FCM] Failed to load booking $bookingId on tap: $e');
        }
      }
    }

    if (isArtisan ||
        type.startsWith('BOOKING') ||
        type.startsWith('PAYMENT') ||
        type.startsWith('DEPOSIT') ||
        type.startsWith('ESCROW') ||
        type.startsWith('MATERIAL') ||
        type.startsWith('PROTECTION')) {
      nav.pushNamedAndRemoveUntil(
        AppRoutes.home,
        (_) => false,
        arguments: bookingsTabIndex,
      );
    } else {
      nav.pushNamed(AppRoutes.notifications);
    }
  }

  static void _showForegroundBanner(RemoteMessage message) {
    final title = message.notification?.title;
    final body = message.notification?.body;
    if ((title == null || title.isEmpty) && (body == null || body.isEmpty)) {
      return;
    }

    final context = AppNavigator.navigatorKey.currentContext;
    if (context == null) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.cyprus,
          duration: const Duration(seconds: 5),
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (title != null && title.isNotEmpty)
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              if (body != null && body.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ],
          ),
          action: SnackBarAction(
            label: 'View',
            textColor: AppColors.sand,
            onPressed: () => _handleNotificationTap(message.data),
          ),
        ),
      );
  }

  /// Fetches the current FCM token and registers it on the backend.
  /// Safe to call after login — failures never block user flow.
  static Future<void> registerDeviceToken() async {
    if (!_initialized) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await _sendTokenToBackend(token);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FCM] Token registration failed: $e');
      }
    }
  }

  static Future<void> _sendTokenToBackend(String token) async {
    try {
      final platform = Platform.isIOS ? 'ios' : 'android';
      await sl<NotificationsRemoteDataSource>().registerDeviceToken(
        token: token,
        platform: platform,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[FCM] Failed to send token to backend: $e');
      }
    }
  }

  static FirebaseOptions? _iosOptionsForFlavor() {
    // ignore: do_not_use_environment
    const apiKey = String.fromEnvironment('FIREBASE_IOS_API_KEY');
    if (apiKey.isEmpty) return null;

    if (AppConfig.isArtisan) {
      return FirebaseOptions(
        apiKey: apiKey,
        appId: '1:789405951611:ios:9f285427acdaddfe3fe4de',
        messagingSenderId: '789405951611',
        projectId: 'fixconnect-451e5',
        storageBucket: 'fixconnect-451e5.firebasestorage.app',
        iosBundleId: 'com.fixconnect.artisan',
      );
    }
    return FirebaseOptions(
      apiKey: apiKey,
      appId: '1:789405951611:ios:a3a52b306f370fe43fe4de',
      messagingSenderId: '789405951611',
      projectId: 'fixconnect-451e5',
      storageBucket: 'fixconnect-451e5.firebasestorage.app',
      iosBundleId: 'com.fixconnect.customer',
    );
  }
}
