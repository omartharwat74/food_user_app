import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_app/core/errors/failures.dart';
import 'package:food_user_app/features/cart/domain/entities/cart.dart';

/// OOZ / Q2: backend-confirmed messages for GET /cart, POST /cart/coupon and
/// POST /orders (all go through CartCheckout::delivery()).
void main() {
  CartAddressIssue? classify(Failure f, {int? sent = 5}) =>
      CartAddressIssue.fromFailure(f, sentAddressId: sent);

  test('422 outside delivery area (ar / en)', () {
    expect(
      classify(const ValidationFailure('العنوان خارج نطاق التوصيل')),
      CartAddressIssue.outsideDeliveryArea,
    );
    expect(
      classify(const ValidationFailure('Address is outside the delivery area')),
      CartAddressIssue.outsideDeliveryArea,
    );
  });

  test('422 missing coordinates', () {
    expect(
      classify(const ValidationFailure('العنوان يحتاج إحداثيات صالحة')),
      CartAddressIssue.missingCoordinates,
    );
  });

  test('404 address not found (mapped to ServerFailure)', () {
    expect(
      classify(const ServerFailure('العنوان غير موجود')),
      CartAddressIssue.notFound,
    );
  });

  test('422 address required', () {
    expect(
      classify(const ValidationFailure('أضف عنواناً أولاً')),
      CartAddressIssue.required,
    );
    // No address was sent → any 422 means the server needs one.
    expect(
      classify(const ValidationFailure('whatever'), sent: null),
      CartAddressIssue.required,
    );
  });

  test('unrelated failures are not address issues', () {
    expect(classify(const ValidationFailure('الكمية غير متاحة')), isNull);
    expect(classify(const NetworkFailure('offline')), isNull);
    expect(classify(const ServerFailure('Server error')), isNull);
  });

  test('Cart.copyWith keeps / clears the issue', () {
    const cart = Cart.empty();
    final blocked = cart.copyWith(
      addressRequired: true,
      addressIssue: CartAddressIssue.outsideDeliveryArea,
    );
    expect(blocked.addressIssue, CartAddressIssue.outsideDeliveryArea);
    expect(blocked.copyWith(subtotal: 1).addressIssue,
        CartAddressIssue.outsideDeliveryArea);
    expect(blocked.copyWith(clearAddressIssue: true).addressIssue, isNull);
  });
}
