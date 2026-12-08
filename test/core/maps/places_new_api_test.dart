import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_app/core/maps/places_new_api.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

void main() {
  group('PlacesNewApi (C14)', () {
    test('autocomplete body: Egypt only, biased to the active city', () {
      final body = PlacesNewApi.autocompleteBody(
        'دمياط',
        languageCode: 'ar',
        biasCenter: const LatLng(31.4432597, 31.67881495),
      );
      expect(body['input'], 'دمياط');
      expect(body['languageCode'], 'ar');
      expect(body['includedRegionCodes'], ['eg']);
      final circle = (body['locationBias'] as Map)['circle'] as Map;
      expect(circle['center'], {
        'latitude': 31.4432597,
        'longitude': 31.67881495,
      });
      expect(circle['radius'], 50000);
    });

    test('no city yet → no bias (never a hard-coded center)', () {
      final body = PlacesNewApi.autocompleteBody('x', languageCode: 'en');
      expect(body.containsKey('locationBias'), isFalse);
    });

    test('headers carry the key and the optional field mask', () {
      expect(PlacesNewApi.headers('k'), {
        'Content-Type': 'application/json',
        'X-Goog-Api-Key': 'k',
      });
      expect(
        PlacesNewApi.headers('k', fieldMask: 'location')['X-Goog-FieldMask'],
        'location',
      );
    });

    test('details uri', () {
      final uri = PlacesNewApi.detailsUri('abc', languageCode: 'en');
      expect(uri.toString(),
          'https://places.googleapis.com/v1/places/abc?languageCode=en');
    });

    test('parses live autocomplete shape', () {
      final list = PlacesNewApi.parseAutocomplete({
        'suggestions': [
          {
            'placePrediction': {
              'place': 'places/ChIJ1',
              'placeId': 'ChIJ1',
              'text': {'text': 'Damietta, قسم دمياط، مصر'},
            },
          },
          {
            'queryPrediction': {
              'text': {'text': 'pizza near me'},
            },
          },
          {
            'placePrediction': {'placeId': '', 'text': {'text': 'x'}},
          },
        ],
      });
      expect(list, hasLength(1));
      expect(list.single.placeId, 'ChIJ1');
      expect(list.single.description, 'Damietta, قسم دمياط، مصر');
    });

    test('empty / error bodies give no suggestions', () {
      expect(PlacesNewApi.parseAutocomplete(<String, dynamic>{}), isEmpty);
      expect(PlacesNewApi.parseAutocomplete('oops'), isEmpty);
    });

    test('parses live details shape', () {
      final d = PlacesNewApi.parseDetails({
        'formattedAddress': ' دمياط، مصر ',
        'location': {'latitude': 31.4175388, 'longitude': 31.8144434},
        'displayName': {'text': 'دمياط', 'languageCode': 'ar'},
      })!;
      expect(d.lat, 31.4175388);
      expect(d.lng, 31.8144434);
      expect(d.formattedAddress, 'دمياط، مصر');
      expect(d.name, 'دمياط');
    });

    test('details without location → null', () {
      expect(PlacesNewApi.parseDetails({'formattedAddress': 'x'}), isNull);
    });

    test('error status from an error body', () {
      expect(
        PlacesNewApi.errorStatus({
          'error': {'code': 403, 'status': 'PERMISSION_DENIED'},
        }),
        'PERMISSION_DENIED',
      );
      expect(PlacesNewApi.errorStatus(<String, dynamic>{}), isNull);
    });
  });
}
