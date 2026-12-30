import 'package:equatable/equatable.dart';
import 'package:food_user_app/features/cart/domain/entities/promo.dart';

class CartCouponResponseDto extends Equatable {
  final double discountAmount;
  final double? offerDiscount;
  final double? couponDiscount;
  final double total;
  final double? subtotal;
  final double? deliveryFee;
  final double? tax;
  final String? code;
  final String? message;

  const CartCouponResponseDto({
    required this.discountAmount,
    this.offerDiscount,
    this.couponDiscount,
    required this.total,
    this.subtotal,
    this.deliveryFee,
    this.tax,
    this.code,
    this.message,
  });

  static double? _parseOptionalDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return num.tryParse(value.toString())?.toDouble();
  }

  factory CartCouponResponseDto.fromJson(
    Map<String, dynamic> json, {
    String? defaultCode,
  }) {
    final msg = json['msg']?.toString() ?? json['message']?.toString();
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : null;

    final summary = data?['summary'] is Map<String, dynamic>
        ? data!['summary'] as Map<String, dynamic>
        : null;

    final coupon = data?['coupon'] is Map<String, dynamic>
        ? data!['coupon'] as Map<String, dynamic>
        : null;

    final parsedOfferDiscount = _parseOptionalDouble(summary?['offer_discount']);
    final parsedCouponDiscount = _parseOptionalDouble(
      summary?['coupon_discount'] ?? coupon?['value'],
    );
    final rawDiscount = summary?['coupon_discount'] ??
        summary?['discount'] ??
        summary?['offer_discount'] ??
        coupon?['value'] ??
        0;

    final rawTotal = summary?['total'] ?? 0;
    // Prefer items_subtotal (pre-discount) over items_total (post-offer-discount)
    // so offer_discount and coupon_discount stack cleanly in the summary UI.
    final rawSubtotal = summary?['items_subtotal'] ?? summary?['items_total'];
    final rawDelivery = summary?['delivery'] ?? summary?['delivery_fee'];
    final rawTax = summary?['tax'];

    final parsedCode = coupon?['code']?.toString() ?? defaultCode;

    return CartCouponResponseDto(
      discountAmount: _parseOptionalDouble(rawDiscount) ?? 0.0,
      offerDiscount: parsedOfferDiscount,
      couponDiscount: parsedCouponDiscount,
      total: _parseOptionalDouble(rawTotal) ?? 0.0,
      subtotal: _parseOptionalDouble(rawSubtotal),
      deliveryFee: _parseOptionalDouble(rawDelivery),
      tax: _parseOptionalDouble(rawTax),
      code: parsedCode,
      message: msg,
    );
  }

  Promo toPromo() {
    return Promo(
      discountAmount: couponDiscount ?? discountAmount,
      total: total,
      code: code,
    );
  }

  @override
  List<Object?> get props => [
        discountAmount,
        offerDiscount,
        couponDiscount,
        total,
        subtotal,
        deliveryFee,
        tax,
        code,
        message,
      ];
}
