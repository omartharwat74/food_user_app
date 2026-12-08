import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_app/features/cities/data/cities_repository.dart';
import 'package:food_user_app/features/cities/domain/active_city.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Q8 / C18: `GET /api/v1/cities` example sent by the backend.
const _response = {
  'status': 200,
  'msg': 'تم جلب المدن بنجاح',
  'data': [
    {
      'id': 1,
      'name': 'دمياط الجديدة',
      'center_lat': 31.4432597,
      'center_lng': 31.67881495,
      'boundary': {
        'type': 'Polygon',
        'coordinates': [
          [
            [31.635269, 31.4141363],
            [31.7223609, 31.4141363],
            [31.7223609, 31.4723832],
            [31.635269, 31.4723832],
            [31.635269, 31.4141363],
          ],
        ],
      },
    },
  ],
};

void main() {
  late ActiveCity city;

  setUp(() {
    city = CitiesRepository.citiesFromResponse(_response).single;
  });

  test('parses the backend example', () {
    expect(city.id, 1);
    expect(city.name, 'دمياط الجديدة');
    expect(city.center, const LatLng(31.4432597, 31.67881495));
    expect(city.boundary, hasLength(5));
  });

  test('GeoJSON [lng, lat] becomes LatLng(lat, lng)', () {
    expect(city.boundary.first, const LatLng(31.4141363, 31.635269));
  });

  test('bounds cover the polygon', () {
    final b = city.bounds!;
    expect(b.southwest, const LatLng(31.4141363, 31.635269));
    expect(b.northeast, const LatLng(31.4723832, 31.7223609));
  });

  test('center is inside, Cairo and Damietta port are outside', () {
    expect(city.contains(city.center), isTrue);
    expect(city.contains(const LatLng(30.0444, 31.2357)), isFalse);
    expect(city.contains(const LatLng(31.4175, 31.8144)), isFalse);
  });

  test('empty data → no cities (map shows "no service area")', () {
    expect(
      CitiesRepository.citiesFromResponse({'status': 200, 'data': []}),
      isEmpty,
    );
  });

  test('city without a center is skipped; without boundary never "outside"',
      () {
    final cities = CitiesRepository.citiesFromResponse({
      'data': [
        {'id': 2, 'name': 'x'},
        {'id': 3, 'name': 'y', 'center_lat': '31.1', 'center_lng': '31.2'},
      ],
    });
    expect(cities.single.id, 3);
    expect(cities.single.hasBoundary, isFalse);
    expect(cities.single.contains(const LatLng(0, 0)), isTrue);
  });

  test('non-map body throws (reported as a failure)', () {
    expect(
      () => CitiesRepository.citiesFromResponse('oops'),
      throwsFormatException,
    );
  });
}
