import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'package:food_user_app/core/constants/api_endpoints.dart';
import 'package:food_user_app/core/errors/exceptions.dart';
import 'package:food_user_app/core/errors/failures.dart';
import 'package:food_user_app/core/network/dio_error_mapper.dart';
import 'package:food_user_app/features/cities/domain/active_city.dart';

/// Active app cities from `GET /api/v1/cities` (public), cached for the
/// session after the first successful load (Q8 / C18).
///
/// ```json
/// {"status": 200, "msg": "...", "data": [
///   {"id": 1, "name": "دمياط الجديدة",
///    "center_lat": 31.4432597, "center_lng": 31.67881495,
///    "boundary": {"type": "Polygon",
///                 "coordinates": [[[31.635269, 31.4141363], ...]]}}]}
/// ```
/// GeoJSON coordinates are `[lng, lat]`.
class CitiesRepository {
  CitiesRepository(this._dio);

  final Dio _dio;
  List<ActiveCity>? _cache;

  /// Last loaded list (null until the first successful load).
  List<ActiveCity>? get cached => _cache;

  /// The city the map should open on: the first active one.
  ActiveCity? get cachedPrimaryCity =>
      (_cache == null || _cache!.isEmpty) ? null : _cache!.first;

  Future<Either<Failure, List<ActiveCity>>> getActiveCities({
    bool forceRefresh = false,
  }) async {
    final cache = _cache;
    if (cache != null && !forceRefresh) return Right(cache);
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.cities);
      final cities = citiesFromResponse(response.data);
      _cache = cities;
      return Right(cities);
    } on DioException catch (e) {
      return Left(_toFailure(DioErrorMapper.map(e)));
    } catch (e) {
      return Left(_toFailure(e));
    }
  }

  static List<ActiveCity> citiesFromResponse(Object? raw) {
    if (raw is! Map<String, dynamic>) {
      throw const FormatException('Invalid cities response');
    }
    final data = raw['data'];
    if (data is! List) return const [];
    return data
        .whereType<Map<String, dynamic>>()
        .map(cityFromJson)
        .whereType<ActiveCity>()
        .toList();
  }

  /// Null when the city has no usable center.
  static ActiveCity? cityFromJson(Map<String, dynamic> json) {
    final lat = _toDouble(json['center_lat']);
    final lng = _toDouble(json['center_lng']);
    if (lat == null || lng == null) return null;
    return ActiveCity(
      id: _toInt(json['id']) ?? 0,
      name: json['name']?.toString() ?? '',
      center: LatLng(lat, lng),
      boundary: _outerRing(json['boundary']),
    );
  }

  /// Outer ring of a GeoJSON Polygon, `[lng, lat]` → [LatLng].
  static List<LatLng> _outerRing(Object? boundary) {
    if (boundary is! Map<String, dynamic>) return const [];
    if (boundary['type']?.toString() != 'Polygon') return const [];
    final rings = boundary['coordinates'];
    if (rings is! List || rings.isEmpty || rings.first is! List) {
      return const [];
    }
    final points = <LatLng>[];
    for (final p in rings.first as List) {
      if (p is! List || p.length < 2) continue;
      final lng = _toDouble(p[0]);
      final lat = _toDouble(p[1]);
      if (lat == null || lng == null) continue;
      points.add(LatLng(lat, lng));
    }
    return points;
  }

  static double? _toDouble(Object? v) =>
      v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '');

  static int? _toInt(Object? v) =>
      v is num ? v.toInt() : int.tryParse(v?.toString() ?? '');

  static Failure _toFailure(Object error) {
    if (error is ServerException) return ServerFailure(error.message);
    if (error is NetworkException) return NetworkFailure(error.message);
    if (error is TimeoutException) return TimeoutFailure(error.message);
    if (error is UnauthorizedException) {
      return UnauthorizedFailure(error.message);
    }
    if (error is UnknownException) return UnknownFailure(error.message);
    if (error is FormatException) return ServerFailure(error.message);
    return UnknownFailure(error.toString());
  }
}
