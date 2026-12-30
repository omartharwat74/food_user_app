import 'package:equatable/equatable.dart';
import 'cart_address_issue.dart';
import 'cart_item.dart';

export 'cart_address_issue.dart';

class CartStore extends Equatable {
  final int? id;
  final String? name;
  final String? image;
  /// Branch address from `GET /cart` → `data.store` (Q6); "" when empty.
  final String? address;

  /// Branch coordinates (Q6); null when the store has none.
  final double? lat;
  final double? lng;
  final num? deliveryFee;
  final num? minOrderAmount;

  const CartStore({
    this.id,
    this.name,
    this.image,
    this.address,
    this.lat,
    this.lng,
    this.deliveryFee,
    this.minOrderAmount,
  });

  @override
  List<Object?> get props => [
    id,
    name,
    image,
    address,
    lat,
    lng,
    deliveryFee,
    minOrderAmount,
  ];
}

class Cart extends Equatable {
  final String id;
  final String? restaurantId;
  final String? restaurantName;
  final String? restaurantAddress;
  final CartStore? store;
  final List<CartItem> items;
  final double subtotal;

  /// What will be charged for delivery (`summary.delivery`). Null when it is
  /// not known yet (e.g. no address); never assumed to be 0 for delivery.
  final double? deliveryFee;
  final double tax;
  final double offerDiscount;
  final double couponDiscount;
  final double discount;
  final double total;
  final bool isSelfPickup;

  /// The `address_id` this cart was priced with (null = server default).
  final int? pricedAddressId;

  /// True when the server needs a delivery address before it can price the
  /// cart (422 `cart_address_required`). The items are kept as they were.
  final bool addressRequired;

  /// Why delivery can't be priced for the address (outside the delivery
  /// area, missing coordinates, ...). Non-null implies [addressRequired].
  final CartAddressIssue? addressIssue;
  final String? couponCode;

  const Cart({
    required this.id,
    this.restaurantId,
    this.restaurantName,
    this.restaurantAddress,
    this.store,
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.tax,
    this.offerDiscount = 0.0,
    this.couponDiscount = 0.0,
    required this.discount,
    required this.total,
    this.isSelfPickup = false,
    this.pricedAddressId,
    this.addressRequired = false,
    this.addressIssue,
    this.couponCode,
  });

  const Cart.empty()
    : id = '',
      restaurantId = null,
      restaurantName = null,
      restaurantAddress = null,
      store = null,
      items = const [],
      subtotal = 0.0,
      deliveryFee = 0.0,
      tax = 0.0,
      offerDiscount = 0.0,
      couponDiscount = 0.0,
      discount = 0.0,
      total = 0.0,
      isSelfPickup = false,
      pricedAddressId = null,
      addressRequired = false,
      addressIssue = null,
      couponCode = null;

  Cart copyWith({
    String? id,
    String? restaurantId,
    String? restaurantName,
    String? restaurantAddress,
    CartStore? store,
    List<CartItem>? items,
    double? subtotal,
    double? deliveryFee,
    double? tax,
    double? offerDiscount,
    double? couponDiscount,
    double? discount,
    double? total,
    bool? isSelfPickup,
    int? pricedAddressId,
    bool? addressRequired,
    CartAddressIssue? addressIssue,
    String? couponCode,
    bool clearAddressIssue = false,
    bool clearDeliveryFee = false,
    bool clearCouponCode = false,
  }) {
    return Cart(
      id: id ?? this.id,
      restaurantId: restaurantId ?? this.restaurantId,
      restaurantName: restaurantName ?? this.restaurantName,
      restaurantAddress: restaurantAddress ?? this.restaurantAddress,
      store: store ?? this.store,
      items: items ?? this.items,
      subtotal: subtotal ?? this.subtotal,
      deliveryFee: clearDeliveryFee ? null : (deliveryFee ?? this.deliveryFee),
      tax: tax ?? this.tax,
      offerDiscount: offerDiscount ?? this.offerDiscount,
      couponDiscount: couponDiscount ?? this.couponDiscount,
      discount: discount ?? this.discount,
      total: total ?? this.total,
      isSelfPickup: isSelfPickup ?? this.isSelfPickup,
      pricedAddressId: pricedAddressId ?? this.pricedAddressId,
      addressRequired: addressRequired ?? this.addressRequired,
      addressIssue: clearAddressIssue
          ? null
          : (addressIssue ?? this.addressIssue),
      couponCode: clearCouponCode ? null : (couponCode ?? this.couponCode),
    );
  }

  @override
  List<Object?> get props => [
    id,
    restaurantId,
    restaurantName,
    restaurantAddress,
    store,
    items,
    subtotal,
    deliveryFee,
    tax,
    offerDiscount,
    couponDiscount,
    discount,
    total,
    isSelfPickup,
    pricedAddressId,
    addressRequired,
    addressIssue,
    couponCode,
  ];
}
