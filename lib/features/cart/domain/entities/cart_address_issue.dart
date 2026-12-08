import 'package:food_user_app/core/errors/failures.dart';

/// Why the server could not price a delivery cart for an address (OOZ / Q2).
///
/// `GET /cart?address_id=`, `POST /cart/coupon` and `POST /orders` all go
/// through the same backend check (`CartCheckout::delivery()`), so they answer
/// the same way. The body is `{status, msg, data: []}`: only the localized
/// `msg` reaches the app (no key), so the issue is recognised by the exact
/// texts the backend confirmed, plus the key name in case it is ever exposed.
///
/// | issue                 | HTTP | key                                  | ar / en msg |
/// |-----------------------|------|--------------------------------------|-------------|
/// | required              | 422  | `cart_address_required`              | أضف عنواناً أولاً |
/// | missingCoordinates    | 422  | `cart_address_coordinates_required`  | العنوان يحتاج إحداثيات صالحة |
/// | outsideDeliveryArea   | 422  | `cart_outside_delivery_area`         | العنوان خارج نطاق التوصيل / Address is outside the delivery area |
/// | notFound              | 404  | `address_not_found`                  | العنوان غير موجود |
///
/// Self pickup never gets these (no area check, delivery = 0).
enum CartAddressIssue {
  required,
  missingCoordinates,
  outsideDeliveryArea,
  notFound;

  static CartAddressIssue? fromFailure(Failure failure, {int? sentAddressId}) {
    final errors = failure is ValidationFailure ? failure.errors : null;
    final text = '${failure.message} ${errors ?? const {}}'.toLowerCase();
    bool has(List<String> needles) => needles.any(text.contains);

    if (has(const [
      'cart_outside_delivery_area',
      'خارج نطاق التوصيل',
      'outside the delivery area',
    ])) {
      return CartAddressIssue.outsideDeliveryArea;
    }
    if (has(const [
      'cart_address_coordinates_required',
      'يحتاج إحداثيات',
      'valid coordinates',
    ])) {
      return CartAddressIssue.missingCoordinates;
    }
    if (has(const [
      'address_not_found',
      'العنوان غير موجود',
      'address not found',
    ])) {
      return CartAddressIssue.notFound;
    }
    if (failure is ValidationFailure &&
        (has(const ['cart_address_required', 'أضف عنوان']) ||
            sentAddressId == null)) {
      return CartAddressIssue.required;
    }
    return null;
  }
}
