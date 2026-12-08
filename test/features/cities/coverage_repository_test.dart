import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_app/core/constants/api_endpoints.dart';
import 'package:food_user_app/features/cities/data/coverage_repository.dart';

/// Response examples from the backend (Postman `User/Addresses/0. Check
/// coverage`, COV / Q1).
void main() {
  group('CoverageRepository.coverageFromResponse', () {
    test('inside New Damietta: covered with city, region and prices', () {
      final result = CoverageRepository.coverageFromResponse({
        'status': 200,
        'msg': 'الموقع داخل نطاق الخدمة',
        'data': {
          'covered': true,
          'city_id': 1,
          'city_name': 'دمياط الجديدة',
          'region_id': 1,
          'region_name': 'الحي الشمالي الغربي',
          'motorcycle_delivery_price': 20,
          'regular_bike_delivery_price': 30,
        },
      });
      expect(result.covered, isTrue);
      expect(result.cityId, 1);
      expect(result.cityName, 'دمياط الجديدة');
      expect(result.regionId, 1);
      expect(result.regionName, 'الحي الشمالي الغربي');
      expect(result.motorcycleDeliveryPrice, 20);
      expect(result.regularBikeDeliveryPrice, 30);
      expect(result.displayName, 'الحي الشمالي الغربي');
    });

    test('outside: covered false, everything else null', () {
      final result = CoverageRepository.coverageFromResponse({
        'status': 200,
        'msg': 'الموقع خارج نطاق الخدمة',
        'data': {
          'covered': false,
          'city_id': null,
          'city_name': null,
          'region_id': null,
          'region_name': null,
          'motorcycle_delivery_price': null,
          'regular_bike_delivery_price': null,
        },
      });
      expect(result.covered, isFalse);
      expect(result.cityName, isNull);
      expect(result.regionName, isNull);
      expect(result.motorcycleDeliveryPrice, isNull);
      expect(result.displayName, isNull);
    });

    test('outside as the live server sends it (price keys missing)', () {
      final result = CoverageRepository.coverageFromResponse({
        'status': 200,
        'msg': 'الموقع خارج نطاق الخدمة',
        'data': {
          'covered': false,
          'city_id': null,
          'city_name': null,
          'region_id': null,
          'region_name': null,
        },
      });
      expect(result.covered, isFalse);
      expect(result.regularBikeDeliveryPrice, isNull);
    });

    test('inside a city but outside every region: city name is shown', () {
      final result = CoverageRepository.coverageFromResponse({
        'status': 200,
        'data': {
          'covered': false,
          'city_id': 1,
          'city_name': 'دمياط الجديدة',
          'region_id': null,
          'region_name': null,
        },
      });
      expect(result.covered, isFalse); // decision is covered only
      expect(result.displayName, 'دمياط الجديدة');
    });

    test('covered given as 1 / "true" is read as true', () {
      expect(
        CoverageRepository.coverageFromResponse({
          'data': {'covered': 1},
        }).covered,
        isTrue,
      );
      expect(
        CoverageRepository.coverageFromResponse({
          'data': {'covered': 'true'},
        }).covered,
        isTrue,
      );
    });

    test('missing data.covered is a format error, not "covered"', () {
      expect(
        () => CoverageRepository.coverageFromResponse({'data': {}}),
        throwsFormatException,
      );
      expect(
        () => CoverageRepository.coverageFromResponse('oops'),
        throwsFormatException,
      );
    });
  });

  test('check-coverage is public (no token needed)', () {
    expect(
      ApiEndpoints.userAddressesCheckCoverage,
      '/api/v1/user-addresses/check-coverage',
    );
    expect(
      ApiEndpoints.publicAuthPaths,
      contains(ApiEndpoints.userAddressesCheckCoverage),
    );
  });
}
