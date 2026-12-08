import 'package:google_maps_flutter/google_maps_flutter.dart';

enum MapPickerMode { add, edit, select, onboarding }

class MapPickerArgs {
  const MapPickerArgs({
    this.initialLatitude,
    this.initialLongitude,
    this.initialAddress,
    this.mode = MapPickerMode.select,
  });

  final double? initialLatitude;
  final double? initialLongitude;
  final String? initialAddress;
  final MapPickerMode mode;

  LatLng? get initialLatLng {
    final latitude = initialLatitude;
    final longitude = initialLongitude;
    if (latitude == null || longitude == null) return null;
    return LatLng(latitude, longitude);
  }
}

/// A confirmed map location: [address] is the geocoded text of exactly
/// [latitude]/[longitude].
class MapPickerResult {
  const MapPickerResult({
    required this.latitude,
    required this.longitude,
    required this.address,
    this.covered,
    this.regionName,
  });

  final double latitude;
  final double longitude;
  final String address;

  /// `check-coverage` answer for this point (COV / Q1); null when the check
  /// could not be made (the server still validates on save).
  final bool? covered;

  /// Delivery region (or city) name from `check-coverage`.
  final String? regionName;
}
