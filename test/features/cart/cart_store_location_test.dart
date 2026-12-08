import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_app/features/cart/data/models/cart_response_dto.dart';

/// `GET /cart` → `data.store` carries the branch address and coordinates
/// (Q6 / L5). Example from Postman `User/Cart/2. Get cart`.
void main() {
  Map<String, dynamic> cartJson(Map<String, dynamic> store) => {
    'status': 200,
    'msg': 'ok',
    'data': {
      'id': 1,
      'store_id': 1,
      'self_pickup': 1,
      'summary': {'items_subtotal': 100, 'delivery': 0, 'total': 100},
      'items': [],
      'store': store,
    },
  };

  test('reads store address, lat and lng', () {
    final cart = CartResponseDto.fromJson(
      cartJson({
        'id': 1,
        'name': 'كينج برجر',
        'logo': 'storage/stores/logo.jpg',
        'address': 'شارع النيل، دمياط الجديدة',
        'lat': 31.4432597,
        'lng': 31.6783145,
        'availability': 'open',
        'unavailable': false,
        'unavailable_reason': null,
      }),
    ).toEntity();

    expect(cart.store?.address, 'شارع النيل، دمياط الجديدة');
    expect(cart.store?.lat, 31.4432597);
    expect(cart.store?.lng, 31.6783145);
    expect(cart.restaurantAddress, 'شارع النيل، دمياط الجديدة');
  });

  test('store without coordinates: lat/lng null, empty address kept', () {
    final cart = CartResponseDto.fromJson(
      cartJson({
        'id': 1,
        'name': 'كينج برجر',
        'address': '',
        'lat': null,
        'lng': null,
      }),
    ).toEntity();

    expect(cart.store?.address, '');
    expect(cart.store?.lat, isNull);
    expect(cart.store?.lng, isNull);
  });

  test('integer coordinates are read as doubles', () {
    final cart = CartResponseDto.fromJson(
      cartJson({'id': 1, 'name': 'x', 'address': 'a', 'lat': 31, 'lng': 32}),
    ).toEntity();
    expect(cart.store?.lat, 31.0);
    expect(cart.store?.lng, 32.0);
  });
}
