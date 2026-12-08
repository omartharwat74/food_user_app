import 'dart:async';
import 'dart:developer';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:dio/dio.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:food_user_app/l10n/app_localizations.dart';

import 'package:food_user_app/features/main/presentation/pages/main_layout.dart';
import 'package:food_user_app/features/order/presentation/cubit/order_history_cubit.dart';

import '../di/injection_container.dart';
import '../router/app_router.dart';
import '../router/route_names.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  log('Handling a background message: ${message.messageId}');
}

class PushNotificationService {
  PushNotificationService._internal();
  static final PushNotificationService _instance =
      PushNotificationService._internal();
  factory PushNotificationService() => _instance;

  // Lazy so the splash can call [markAppReady] without Firebase (tests).
  FirebaseMessaging get _fcm => FirebaseMessaging.instance;
  Dio? _dio;
  bool _isInitialized = false;

  /// True once the splash has handed over to the main app, so the router can
  /// take a push on top of home (N3).
  bool _appReady = false;

  /// An order opened from a notification before the app was ready.
  String? _pendingOrderId;

  /// A notification without an order id was tapped before the app was ready.
  bool _pendingOpenOrders = false;

  final StreamController<String> _orderUpdates =
      StreamController<String>.broadcast();

  /// Sent on [orderUpdates] when a notification can't be tied to one order:
  /// every open order screen should reload.
  static const String anyOrder = '*';

  /// Order ids from notifications received while the app is in the
  /// foreground ([anyOrder] when the id is unknown). Open order screens
  /// reload when their id comes through (N2).
  Stream<String> get orderUpdates => _orderUpdates.stream;

  /// Order id from an FCM data payload (N1).
  ///
  /// Backend (Q5): order status pushes currently carry **no data payload**,
  /// only `notification.title/body` (statuses: confirmed, rejected,
  /// ready_for_pickup, assigned, on_the_way, delivered). So this usually
  /// returns null and the tap opens the orders list instead. If the backend
  /// adds data later, `order_id`, then `orderId`, then `id` (when `type`
  /// mentions an order) are read.
  @visibleForTesting
  static String? orderIdFromPayload(Map<String, dynamic> data) {
    String? clean(Object? value) {
      final text = value?.toString().trim();
      return (text == null || text.isEmpty || text == '0') ? null : text;
    }

    final explicit = clean(data['order_id']) ?? clean(data['orderId']);
    if (explicit != null) return explicit;

    final type = data['type']?.toString().toLowerCase() ?? '';
    if (type.contains('order')) return clean(data['id']);
    return null;
  }

  Future<void> init({required Dio dio}) async {
    if (_isInitialized) return;
    _isInitialized = true;
    _dio = dio;

    // Register handlers before anything that can wait on the user (the
    // permission prompt), so no tap is missed.
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessage);
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

    try {
      final initialMessage = await _fcm.getInitialMessage();
      if (initialMessage != null) {
        _handleMessage(initialMessage);
      }
    } catch (e) {
      log('Error reading initial FCM message: $e');
    }

    final settings = await _fcm.requestPermission(
      alert: true,
      announcement: false,
      badge: true,
      carPlay: false,
      criticalAlert: false,
      provisional: false,
      sound: true,
    );

    log('User granted permission: ${settings.authorizationStatus}');

    try {
      final token = await _fcm.getToken().timeout(
        const Duration(seconds: 4),
        onTimeout: () {
          log('FCM getToken timed out (APNs token may not be ready)');
          return null;
        },
      );
      if (token != null) {
        await _syncTokenWithServer(token);
      }
    } catch (e) {
      log('Error getting FCM token: $e');
    }

    _fcm.onTokenRefresh.listen((newToken) {
      _syncTokenWithServer(newToken);
    });
  }

  /// Called by the splash once it has navigated into the app. Opens any
  /// order whose notification launched the app (N3).
  void markAppReady() {
    if (_appReady) return;
    _appReady = true;
    final pending = _pendingOrderId;
    final openOrders = _pendingOpenOrders;
    _pendingOrderId = null;
    _pendingOpenOrders = false;
    if (pending != null) {
      _openOrder(pending);
    } else if (openOrders) {
      _openOrdersList();
    }
  }

  void _handleMessage(RemoteMessage message) {
    final orderId = orderIdFromPayload(message.data);
    if (orderId == null) {
      // Q5: no data payload → the user can't be taken to one order; show
      // their orders, where the updated one is listed.
      log('Notification tap without an order id → orders list');
      if (_appReady) {
        _openOrdersList();
      } else {
        _pendingOpenOrders = true;
      }
      return;
    }
    // LEGACY (N1): before Q5 a tap without an order id did nothing:
    // if (orderId == null) {
    //   log('Notification tap without an order id: ${message.data.keys}');
    //   return;
    // }
    if (_appReady) {
      _openOrder(orderId);
    } else {
      _pendingOrderId = orderId;
    }
  }

  void _openOrder(String orderId) {
    // Let the route the splash just went to build first.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppRouter.router.push(RouteNames.orderDetailFor(orderId));
    });
  }

  /// Home → Orders tab (index 2), with a fresh list.
  void _openOrdersList() {
    _refreshOrderHistory();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppRouter.router.go(RouteNames.home);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        MainLayout.globalKey.currentState?.changeIndex(2);
      });
    });
  }

  void _refreshOrderHistory() {
    if (!sl.isRegistered<OrderHistoryCubit>()) return;
    final cubit = sl<OrderHistoryCubit>();
    if (!cubit.isClosed) unawaited(cubit.refreshOrders());
  }

  void _handleForegroundMessage(RemoteMessage message) {
    final orderId = orderIdFromPayload(message.data);
    // LEGACY (N1): if (orderId != null) _orderUpdates.add(orderId);
    // Q5: without an id, every open order screen reloads.
    _orderUpdates.add(orderId ?? anyOrder);
    _refreshOrderHistory();

    final notification = message.notification;
    final title = notification?.title?.trim() ?? '';
    final body = notification?.body?.trim() ?? '';
    final text = [title, body].where((s) => s.isNotEmpty).join('\n');
    if (text.isEmpty) return;

    final messenger = AppRouter.scaffoldMessengerKey.currentState;
    final context = AppRouter.scaffoldMessengerKey.currentContext;
    if (messenger == null || context == null) return;
    final l10n = AppLocalizations.of(context);

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          action: l10n == null
              ? null
              : orderId != null
              ? SnackBarAction(
                  label: l10n.orderDetails,
                  onPressed: () =>
                      AppRouter.router.push(RouteNames.orderDetailFor(orderId)),
                )
              : SnackBarAction(
                  label: l10n.ordersTitle,
                  onPressed: _openOrdersList,
                ),
        ),
      );
  }

  Future<void> _syncTokenWithServer(String token) async {
    if (_dio == null) return;
    try {
      final deviceInfo = DeviceInfoPlugin();
      String deviceId = 'unknown_device_id';
      String platform = 'android';

      if (kIsWeb) {
        platform = 'web';
        final webBrowserInfo = await deviceInfo.webBrowserInfo;
        deviceId = webBrowserInfo.userAgent ?? 'unknown_web_device';
      } else if (Platform.isIOS) {
        platform = 'ios';
        final iosInfo = await deviceInfo.iosInfo;
        deviceId = iosInfo.identifierForVendor ?? 'unknown_ios_device';
      } else if (Platform.isAndroid) {
        platform = 'android';
        final androidInfo = await deviceInfo.androidInfo;
        deviceId = androidInfo.id;
      }

      final data = {
        'device_id': deviceId,
        'fcm_token': token,
        'platform': platform,
      };

      final response = await _dio!.patch('/api/v1/auth/update-fcm', data: data);

      if (response.statusCode == 200 || response.statusCode == 204) {
        log('FCM token synced successfully');
      } else {
        log('Failed to sync FCM token: ${response.statusCode}');
      }
    } catch (e) {
      log('Error syncing FCM token: $e');
    }
  }
}
