import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// TEST ONLY: "pretend the phone is in New Damietta".
///
/// When [active], every place that reads the device location gets
/// [newDamietta] instead (no GPS / permission needed), so the app can be
/// tested from outside the service city.
///
/// The switch is shown in debug/profile builds, and in a release build only
/// when built with `--dart-define=ENABLE_TEST_TOOLS=true`. Store builds never
/// show it, and then [active] is always false.
class TestLocation {
  TestLocation._();

  static const bool toolsEnabled = bool.fromEnvironment(
    'ENABLE_TEST_TOOLS',
    defaultValue: !kReleaseMode,
  );

  /// New Damietta center as returned by `GET /api/v1/cities`.
  static const LatLng newDamietta = LatLng(31.4432597, 31.67881495);

  static const String _prefsKey = 'test_location_new_damietta';

  static final ValueNotifier<bool> enabled = ValueNotifier<bool>(false);
  static SharedPreferences? _prefs;

  /// True when the fake location must be used.
  static bool get active => toolsEnabled && enabled.value;

  static void load(SharedPreferences? prefs) {
    _prefs = prefs;
    if (!toolsEnabled) return;
    enabled.value = prefs?.getBool(_prefsKey) ?? false;
  }

  static Future<void> setEnabled(bool value) async {
    if (!toolsEnabled) return;
    enabled.value = value;
    await _prefs?.setBool(_prefsKey, value);
  }

  /// [newDamietta] as a geolocator [Position].
  static Position get position => Position(
    latitude: newDamietta.latitude,
    longitude: newDamietta.longitude,
    timestamp: DateTime.now(),
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
    isMocked: true,
  );
}

/// Fixed pill at the top of every screen that flips [TestLocation].
/// Renders only [child] when test tools are disabled.
class TestLocationToggle extends StatelessWidget {
  const TestLocationToggle({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!TestLocation.toolsEnabled) return child;
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      children: [
        child,
        Positioned(
          top: top + 2,
          left: 0,
          right: 0,
          child: Center(
            child: ValueListenableBuilder<bool>(
              valueListenable: TestLocation.enabled,
              builder: (context, on, _) => Material(
                color: on ? Colors.green.shade700 : Colors.black87,
                borderRadius: BorderRadius.circular(16),
                elevation: 4,
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => TestLocation.setEnabled(!on),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          on ? Icons.location_on : Icons.location_off,
                          size: 14,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          on ? 'TEST GPS: دمياط الجديدة ✓' : 'TEST GPS: OFF',
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
