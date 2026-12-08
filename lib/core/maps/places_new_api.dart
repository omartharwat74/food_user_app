import 'package:google_maps_flutter/google_maps_flutter.dart';
// LEGACY (C18 / Q8): import 'package:food_user_app/core/constants/app_constants.dart';

/// Places API (New) helpers (C14).
///
/// Replaces the legacy `maps/api/place/autocomplete` + `place/details`
/// endpoints (new Google Cloud projects can't enable legacy Places).
///
/// Shapes verified against the live API:
/// - `POST https://places.googleapis.com/v1/places:autocomplete`
///   → `{suggestions: [{placePrediction: {placeId, text: {text}}}]}`
///   (an empty result is `{}`).
/// - `GET https://places.googleapis.com/v1/places/{placeId}`
///   with `X-Goog-FieldMask: location,formattedAddress,displayName`
///   → `{location: {latitude, longitude}, formattedAddress, displayName: {text}}`.
class PlacesNewApi {
  PlacesNewApi._();

  static const String host = 'places.googleapis.com';
  static const String autocompletePath = '/v1/places:autocomplete';
  static const String detailsFieldMask = 'location,formattedAddress,displayName';

  /// Bias radius around the active city (the API maximum is 50 km).
  static const double biasRadiusMeters = 50000;

  static Uri autocompleteUri() => Uri.https(host, autocompletePath);

  static Uri detailsUri(String placeId, {required String languageCode}) =>
      Uri.https(host, '/v1/places/$placeId', {'languageCode': languageCode});

  static Map<String, String> headers(
    String apiKey, {
    String? fieldMask,
  }) => {
    'Content-Type': 'application/json',
    'X-Goog-Api-Key': apiKey,
    if (fieldMask != null) 'X-Goog-FieldMask': fieldMask,
  };

  /// Request body: Egypt only, biased to the active city when it is known
  /// ([biasCenter] from `GET /api/v1/cities`). No hard-coded fallback.
  static Map<String, dynamic> autocompleteBody(
    String input, {
    required String languageCode,
    LatLng? biasCenter,
  }) => {
    'input': input,
    'languageCode': languageCode,
    'includedRegionCodes': ['eg'],
    if (biasCenter != null)
      'locationBias': {
        'circle': {
          'center': {
            'latitude': biasCenter.latitude,
            'longitude': biasCenter.longitude,
          },
          'radius': biasRadiusMeters,
        },
      },
  };
  // LEGACY (C18 / Q8): bias used the fixed AppConstants center:
  //   double centerLat = AppConstants.defaultCityLat,
  //   double centerLng = AppConstants.defaultCityLng,

  /// Parses autocomplete suggestions into (placeId, description) pairs.
  /// Query predictions (no placeId) are skipped.
  static List<PlaceSuggestion> parseAutocomplete(Object? body) {
    if (body is! Map<String, dynamic>) return const [];
    final raw = body['suggestions'];
    if (raw is! List) return const [];
    final out = <PlaceSuggestion>[];
    for (final s in raw.whereType<Map<String, dynamic>>()) {
      final p = s['placePrediction'];
      if (p is! Map<String, dynamic>) continue;
      final id = p['placeId'] as String? ?? '';
      final text = p['text'];
      final description = text is Map<String, dynamic>
          ? (text['text'] as String? ?? '')
          : '';
      if (id.isEmpty) continue;
      out.add(PlaceSuggestion(placeId: id, description: description));
    }
    return out;
  }

  /// Parses place details. Returns null when the location is missing.
  static PlaceDetails? parseDetails(Object? body) {
    if (body is! Map<String, dynamic>) return null;
    final location = body['location'];
    if (location is! Map<String, dynamic>) return null;
    final lat = (location['latitude'] as num?)?.toDouble();
    final lng = (location['longitude'] as num?)?.toDouble();
    if (lat == null || lng == null) return null;
    final displayName = body['displayName'];
    return PlaceDetails(
      lat: lat,
      lng: lng,
      formattedAddress: (body['formattedAddress'] as String?)?.trim(),
      name: displayName is Map<String, dynamic>
          ? displayName['text'] as String?
          : null,
    );
  }

  /// Error status from a Places (New) error body, e.g. `PERMISSION_DENIED`.
  static String? errorStatus(Object? body) {
    if (body is! Map<String, dynamic>) return null;
    final error = body['error'];
    return error is Map<String, dynamic> ? error['status'] as String? : null;
  }
}

class PlaceSuggestion {
  const PlaceSuggestion({required this.placeId, required this.description});

  final String placeId;
  final String description;
}

class PlaceDetails {
  const PlaceDetails({
    required this.lat,
    required this.lng,
    this.formattedAddress,
    this.name,
  });

  final double lat;
  final double lng;
  final String? formattedAddress;
  final String? name;
}
