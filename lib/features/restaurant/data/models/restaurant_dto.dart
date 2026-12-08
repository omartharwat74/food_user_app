// ignore_for_file: unused_element

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:food_user_app/features/restaurant/domain/entities/restaurant.dart';

import 'package:food_user_app/core/utils/bool_converter.dart';
import 'package:food_user_app/features/restaurant/data/models/review_dto.dart';

part 'restaurant_dto.freezed.dart';
part 'restaurant_dto.g.dart';

// Top-level helper: safely converts any JSON value to String.
String _idFromJson(dynamic value) => value?.toString() ?? '';

@freezed
abstract class RestaurantDto with _$RestaurantDto {
  const factory RestaurantDto({
    @JsonKey(fromJson: _idFromJson) @Default('') String id,
    String? name,
    // List-view fields (legacy camelCase, kept for backward compat)
    String? cuisineType,
    String? coverImageUrl,
    double? rating,
    @JsonKey(name: 'rating_avg') dynamic ratingAvg,
    @JsonKey(name: 'rating_count') int? ratingCount,
    @JsonKey(name: 'prep_time_from') int? deliveryTimeMin,
    @JsonKey(name: 'prep_time_to') int? deliveryTimeMax,
    @JsonKey(name: 'delivery_fee') double? deliveryFee,
    @JsonKey(name: 'min_order_amount') num? minOrderAmount,
    @IntBoolConverter() @JsonKey(name: 'is_favorited') bool? isFavorited,
    // Store-detail fields (new API snake_case)
    @JsonKey(name: 'logo') String? logoUrl,
    @JsonKey(name: 'cover') String? coverUrl,
    String? description,
    @IntBoolConverter() @JsonKey(name: 'is_available') bool? isAvailable,
    @IntBoolConverter() @JsonKey(name: 'is_open') bool? isOpen,
    @IntBoolConverter() @JsonKey(name: 'is_major') bool? isMajor,
    String? address,
    @JsonKey(name: 'rating_distribution')
    Map<String, dynamic>? ratingDistribution,
    @Default([]) List<ReviewDto> reviews,
    @IntBoolConverter() @JsonKey(name: 'reviews_has_more') bool? reviewsHasMore,
    String? availability,
  }) = _RestaurantDto;

  factory RestaurantDto.fromJson(Map<String, dynamic> json) {
    final map = Map<String, dynamic>.from(json);
    if (!map.containsKey('is_favorited') && map.containsKey('is_fav')) {
      map['is_favorited'] = map['is_fav'];
    }
    if (map['delivery_price'] != null) {
      final dp = map['delivery_price'];
      if (dp is num) {
        map['delivery_fee'] = dp.toDouble();
      } else if (dp is String) {
        map['delivery_fee'] = double.tryParse(dp);
      }
    }
    if ((map['cuisineType'] == null ||
            map['cuisineType'].toString().trim().isEmpty) &&
        map['tags'] is List) {
      final tags = (map['tags'] as List)
          .map((t) => t is Map ? t['name']?.toString() : null)
          .whereType<String>()
          .where((name) => name.trim().isNotEmpty)
          .join(' • ');
      if (tags.isNotEmpty) {
        map['cuisineType'] = tags;
      }
    }
    if (map['availability'] == null && map['status'] != null) {
      map['availability'] = map['status'];
    }
    if (map['availability'] != null) {
      final avail = map['availability'].toString().toLowerCase();
      map['is_open'] ??= (avail == 'open');
      map['is_available'] ??= (avail == 'open');
    }
    return _$RestaurantDtoFromJson(map);
  }
}

extension RestaurantDtoMapper on RestaurantDto {
  Restaurant toEntity() {
    final resolvedIsOpen =
        isOpen ?? (isAvailable ?? (availability?.toLowerCase() == 'open'));
    final resolvedIsAvailable =
        isAvailable ?? isOpen ?? (availability?.toLowerCase() == 'open');
    final resolvedAvailability = availability ??
        ((resolvedIsOpen == false || resolvedIsAvailable == false)
            ? 'closed'
            : 'open');

    return Restaurant(
      id: id,
      name: name ?? '',
      cuisineType: cuisineType ?? '',
      // Prefer the detailed `cover` field, fall back to `coverImageUrl`
      coverImageUrl: coverUrl ?? coverImageUrl ?? '',
      logoUrl: logoUrl ?? '',
      description: description ?? '',
      rating: (ratingAvg is num)
          ? ratingAvg.toDouble()
          : (double.tryParse(ratingAvg?.toString() ?? '') ?? rating ?? 0.0),
      ratingCount: ratingCount ?? 0,
      deliveryTimeMin: deliveryTimeMin ?? 0,
      deliveryTimeMax: deliveryTimeMax ?? 0,
      deliveryFee: deliveryFee ?? 0.0,
      minOrderAmount: minOrderAmount?.toDouble(),
      isFavorited: isFavorited ?? false,
      isAvailable: resolvedIsAvailable,
      isMajor: isMajor ?? false,
      availability: resolvedAvailability,
      address: address ?? '',
      ratingDistribution: ratingDistribution ?? const {},
      reviews: reviews.map((r) => r.toEntity()).toList(),
      reviewsHasMore: reviewsHasMore ?? false,
    );
  }
}
