import 'package:food_user_app/features/cart/domain/entities/cart.dart';
import 'package:food_user_app/features/cart/domain/entities/cart_item.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:food_user_app/core/utils/bool_converter.dart';

part 'cart_response_dto.g.dart';

@JsonSerializable()
class CartResponseDto {
  @IntBoolConverter()
  final bool status;
  final String? message;
  final CartSummaryDto data;

  CartResponseDto({
    required this.status,
    required this.message,
    required this.data,
  });

  factory CartResponseDto.fromJson(Map<String, dynamic> json) =>
      _$CartResponseDtoFromJson(json);

  Map<String, dynamic> toJson() => _$CartResponseDtoToJson(this);
}

@JsonSerializable()
class CartSummaryDetailsDto {
  @JsonKey(name: 'items_subtotal')
  final num? itemsSubtotal;
  @JsonKey(name: 'offer_discount')
  final num? offerDiscount;
  @JsonKey(name: 'coupon_discount')
  final num? couponDiscount;
  final num? delivery;
  final num? tax;
  final num? total;
  @JsonKey(name: 'self_pickup')
  @IntBoolConverter()
  final bool? selfPickup;

  CartSummaryDetailsDto({
    this.itemsSubtotal,
    this.offerDiscount,
    this.couponDiscount,
    this.delivery,
    this.tax,
    this.total,
    this.selfPickup,
  });

  factory CartSummaryDetailsDto.fromJson(Map<String, dynamic> json) =>
      _$CartSummaryDetailsDtoFromJson(json);

  Map<String, dynamic> toJson() => _$CartSummaryDetailsDtoToJson(this);
}

@JsonSerializable()
class CartSummaryDto {
  final int? id;
  @JsonKey(name: 'user_id')
  final int? userId;
  @JsonKey(name: 'store_id')
  final int? storeId;

  final CartSummaryDetailsDto? summary;

  @JsonKey(name: 'coupon_code')
  final String? couponCode;

  @JsonKey(name: 'self_pickup')
  @IntBoolConverter()
  final bool? selfPickup;

  @JsonKey(defaultValue: [])
  final List<CartItemDto>? items;

  final CartStoreBriefDto? store;

  CartSummaryDto({
    required this.id,
    required this.userId,
    this.storeId,
    this.summary,
    this.couponCode,
    this.selfPickup,
    required this.items,
    this.store,
  });

  factory CartSummaryDto.fromJson(Map<String, dynamic> json) =>
      _$CartSummaryDtoFromJson(json);

  Map<String, dynamic> toJson() => _$CartSummaryDtoToJson(this);
}

@JsonSerializable()
class CartItemDto {
  final int? id;
  @JsonKey(name: 'product_id')
  final int? productId;
  final int? quantity;
  final num? price;
  @JsonKey(name: 'unit_price')
  final num? unitPrice;
  final num? total;
  @JsonKey(name: 'total_price')
  final num? totalPrice;
  final String? name;
  final String? image;
  final String? note;

  @JsonKey(name: 'option_value_ids', defaultValue: [])
  final List<int>? optionValueIds;

  CartItemDto({
    required this.id,
    required this.productId,
    required this.quantity,
    this.price,
    this.unitPrice,
    this.total,
    this.totalPrice,
    required this.name,
    this.image,
    this.note,
    required this.optionValueIds,
  });

  factory CartItemDto.fromJson(Map<String, dynamic> json) {
    final item = _$CartItemDtoFromJson(json);
    return CartItemDto(
      id: item.id,
      productId: item.productId,
      quantity: item.quantity,
      price: item.price,
      unitPrice: item.unitPrice,
      total: item.total,
      totalPrice: item.totalPrice,
      name: item.name,
      image: item.image,
      note: json['note']?.toString() ?? json['notes']?.toString(),
      optionValueIds: item.optionValueIds,
    );
  }

  Map<String, dynamic> toJson() => _$CartItemDtoToJson(this);
}

typedef CartStoreDto = CartStoreBriefDto;

@JsonSerializable()
class CartStoreBriefDto {
  final int? id;
  final String? name;
  final String? image;
  @JsonKey(name: 'delivery_fee')
  final num? deliveryFee;
  @JsonKey(name: 'min_order_amount')
  final num? minOrderAmount;
  final String? address;

  /// Store coordinates (Q6): numbers, or null when the store has none.
  final num? lat;
  final num? lng;

  CartStoreBriefDto({
    required this.id,
    required this.name,
    this.image,
    this.deliveryFee,
    this.minOrderAmount,
    this.address,
    this.lat,
    this.lng,
  });

  factory CartStoreBriefDto.fromJson(Map<String, dynamic> json) =>
      _$CartStoreBriefDtoFromJson(json);

  Map<String, dynamic> toJson() => _$CartStoreBriefDtoToJson(this);

  CartStore toEntity() => CartStore(
    id: id,
    name: name,
    image: image,
    address: address,
    lat: lat?.toDouble(),
    lng: lng?.toDouble(),
    deliveryFee: deliveryFee,
    minOrderAmount: minOrderAmount,
  );
}

extension CartResponseDtoMapper on CartResponseDto {
  Cart toEntity() {
    return Cart(
      id: data.id?.toString() ?? '',
      restaurantId:
          data.storeId?.toString() ?? data.store?.id?.toString() ?? '',
      restaurantName: data.store?.name ?? '',
      restaurantAddress: data.store?.address ?? '',
      store: data.store?.toEntity(),
      items: (data.items ?? [])
          .map(
            (item) => CartItem(
              id: item.id?.toString() ?? '',
              menuItemId: item.productId?.toString() ?? '',
              name: item.name ?? '',
              price: (item.unitPrice ?? item.price ?? 0).toDouble(),
              unitPrice: (item.unitPrice ?? item.price ?? 0).toDouble(),
              totalPrice: (item.totalPrice ?? item.total ?? 0).toDouble(),
              imageAsset: item.image ?? '',
              quantity: item.quantity ?? 1,
              selectedModifiers: (item.optionValueIds ?? [])
                  .map((id) => <String, dynamic>{'option_id': id})
                  .toList(),
              notes: item.note ?? '',
            ),
          )
          .toList(),
      subtotal: (data.summary?.itemsSubtotal ?? 0).toDouble(),
      offerDiscount: (data.summary?.offerDiscount ?? 0).toDouble(),
      couponDiscount: (data.summary?.couponDiscount ?? 0).toDouble(),
      deliveryFee: data.summary?.delivery?.toDouble() ??
          ((data.selfPickup ?? data.summary?.selfPickup ?? false) ? 0.0 : null),
      tax: (data.summary?.tax ?? 0).toDouble(),
      discount:
          ((data.summary?.offerDiscount ?? 0) +
                  (data.summary?.couponDiscount ?? 0))
              .toDouble(),
      total: (data.summary?.total ?? 0).toDouble(),
      isSelfPickup: (data.selfPickup ?? data.summary?.selfPickup ?? false),
      couponCode: data.couponCode,
    );
  }
}
