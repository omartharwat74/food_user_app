import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:food_user_app/app.dart';
import 'package:food_user_app/core/di/injection_container.dart' as di;
import 'package:food_user_app/core/localization/locale_controller.dart';
import 'package:food_user_app/core/theme/theme_controller.dart';
import 'package:food_user_app/features/profile/presentation/controllers/saved_addresses_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/network/dio_client.dart';
import 'core/services/push_notification_service.dart';
import 'core/testing/test_location.dart';
import 'firebase_options.dart';

void main() async {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.immersiveSticky,
      );

      try {
        await dotenv.load(fileName: '.env');
      } catch (e) {
        // Missing .env: the app still runs; Google web services (geocoding,
        // places search) are unavailable.
        debugPrint('⚠️ .env not loaded: $e');
      }

      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );

        final prefs = await SharedPreferences.getInstance();
        await di.init(prefs: prefs);
        TestLocation.load(prefs); // TEST ONLY switch state


        final localeController = LocaleController(prefs);
        localeController.hydrate();
        if (!di.sl.isRegistered<LocaleController>()) {
          di.sl.registerSingleton<LocaleController>(localeController);
        }

        final themeController = ThemeController(prefs);
        themeController.hydrate();

        final dioClient = di.sl<DioClient>();
        unawaited(
          PushNotificationService()
              .init(dio: dioClient.dio)
              .catchError((e, st) {
            debugPrint('⚠️ PushNotificationService init error: $e');
          }),
        );

        final savedAddressesController = SavedAddressesController(
          getSavedAddressesUseCase: di.sl(),
          saveAddressUseCase: di.sl(),
          updateAddressUseCase: di.sl(),
          deleteAddressUseCase: di.sl(),
          setDefaultAddressUseCase: di.sl(),
          prefs: prefs,
        );
        if (di.sl.isRegistered<SavedAddressesController>()) {
          di.sl.unregister<SavedAddressesController>();
        }
        di.sl.registerSingleton<SavedAddressesController>(
          savedAddressesController,
        );

        runApp(
          App(
            localeController: localeController,
            themeController: themeController,
            savedAddressesController: savedAddressesController,
          ),
        );
      } catch (e, stackTrace) {
        debugPrint('🔥 CRITICAL INIT ERROR: $e');
        debugPrint('🔥 STACKTRACE: $stackTrace');
      }
    },
    (error, stackTrace) {
      debugPrint('🔥 UNHANDLED ERROR: $error');
    },
  );
}
