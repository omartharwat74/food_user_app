class AppConstants {
  AppConstants._();

  // LEGACY (C18 / Q8): the fixed city center is replaced by the active city
  // from `GET /api/v1/cities` (CitiesRepository). Backend: never fall back to
  // a hard-coded location.
  // import 'package:google_maps_flutter/google_maps_flutter.dart';
  // /// Center of the currently active service city (New Damietta). Used as the
  // /// map fallback when the user's location is unknown.
  // static const double defaultCityLat = 31.43;
  // static const double defaultCityLng = 31.68;
  // static const LatLng defaultCityCenter = LatLng(defaultCityLat, defaultCityLng);

  /// City-wide zoom used when the map opens on the active city's center.
  static const double defaultCityZoom = 13;
}
