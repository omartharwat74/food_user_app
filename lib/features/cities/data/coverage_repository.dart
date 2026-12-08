import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'package:food_user_app/core/constants/api_endpoints.dart';
import 'package:food_user_app/core/errors/exceptions.dart';
import 'package:food_user_app/core/errors/failures.dart';
import 'package:food_user_app/core/network/dio_error_mapper.dart';
import 'package:food_user_app/features/cities/domain/coverage_result.dart';

/// `GET /api/v1/user-addresses/check-coverage?lat=&long=` (public, COV / Q1).
///
/// Always HTTP 200; the answer is `data.covered`:
/// ```json
/// {"status": 200, "msg": "الموقع داخل نطاق الخدمة", "data": {
///   "covered": true, "city_id": 1, "city_name": "دمياط الجديدة",
///   "region_id": 1, "region_name": "الحي الشمالي الغربي",
///   "motorcycle_delivery_price": 20, "regular_bike_delivery_price": 30}}
/// ```
/// Outside: `covered: false` and the other fields null (the live server
/// may omit the price keys).
class CoverageRepository {
  CoverageRepository(this._dio);

  final Dio _dio;

  Future<Either<Failure, CoverageResult>> checkCoverage(LatLng point) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.userAddressesCheckCoverage,
        queryParameters: {'lat': point.latitude, 'long': point.longitude},
      );
      return Right(coverageFromResponse(response.data));
    } on DioException catch (e) {
      return Left(_toFailure(DioErrorMapper.map(e)));
    } catch (e) {
      return Left(_toFailure(e));
    }
  }

  static CoverageResult coverageFromResponse(Object? raw) {
    if (raw is! Map<String, dynamic>) {
      throw const FormatException('Invalid check-coverage response');
    }
    final data = raw['data'];
    if (data is! Map<String, dynamic> || data['covered'] == null) {
      throw const FormatException('check-coverage: missing data.covered');
    }
    return CoverageResult(
      covered: _toBool(data['covered']),
      cityId: _toInt(data['city_id']),
      cityName: _toText(data['city_name']),
      regionId: _toInt(data['region_id']),
      regionName: _toText(data['region_name']),
      motorcycleDeliveryPrice: _toDouble(data['motorcycle_delivery_price']),
      regularBikeDeliveryPrice: _toDouble(data['regular_bike_delivery_price']),
    );
  }

  static bool _toBool(Object? v) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    final s = v.toString().trim().toLowerCase();
    return s == 'true' || s == '1';
  }

  static String? _toText(Object? v) {
    final s = v?.toString().trim();
    return (s == null || s.isEmpty) ? null : s;
  }

  static double? _toDouble(Object? v) {
    if (v == null) return null;
    return v is num ? v.toDouble() : double.tryParse(v.toString());
  }

  static int? _toInt(Object? v) {
    if (v == null) return null;
    return v is num ? v.toInt() : int.tryParse(v.toString());
  }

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
