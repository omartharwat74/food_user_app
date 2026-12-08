import 'package:equatable/equatable.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// A city where the app is active (`GET /api/v1/cities`, Q8 / C18).
///
/// [center] is an approximate map center (fallback when the user's location
/// is unavailable). [boundary] is the outer ring of the city polygon, already
/// converted from GeoJSON `[lng, lat]` to [LatLng].
///
/// The boundary is for camera framing and a UX hint only: the real delivery
/// coverage decision is `check-coverage` (a point must be inside a region of
/// the active city).
class ActiveCity extends Equatable {
  const ActiveCity({
    required this.id,
    required this.name,
    required this.center,
    this.boundary = const [],
  });

  final int id;
  final String name;
  final LatLng center;
  final List<LatLng> boundary;

  bool get hasBoundary => boundary.length >= 3;

  /// Bounding box of [boundary] (null without a usable polygon).
  LatLngBounds? get bounds {
    if (!hasBoundary) return null;
    var minLat = boundary.first.latitude, maxLat = minLat;
    var minLng = boundary.first.longitude, maxLng = minLng;
    for (final p in boundary) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    return LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
  }

  /// Whether [point] is inside [boundary] (ray casting). Without a boundary
  /// nothing can be said, so it returns true (no false "outside" warning).
  bool contains(LatLng point) {
    if (!hasBoundary) return true;
    final x = point.longitude, y = point.latitude;
    var inside = false;
    for (var i = 0, j = boundary.length - 1; i < boundary.length; j = i++) {
      final xi = boundary[i].longitude, yi = boundary[i].latitude;
      final xj = boundary[j].longitude, yj = boundary[j].latitude;
      final crosses = (yi > y) != (yj > y) &&
          x < (xj - xi) * (y - yi) / (yj - yi) + xi;
      if (crosses) inside = !inside;
    }
    return inside;
  }

  @override
  List<Object?> get props => [id, name, center, boundary];
}
