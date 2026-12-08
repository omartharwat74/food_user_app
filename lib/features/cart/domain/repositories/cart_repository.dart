import 'package:dartz/dartz.dart';
import 'package:food_user_app/core/errors/failures.dart';
import 'package:food_user_app/features/cart/data/models/cart_coupon_response_dto.dart';
import 'package:food_user_app/features/cart/domain/entities/cart.dart';
import 'package:food_user_app/features/cart/domain/entities/cart_extra_item.dart';
// LEGACY (C15): import 'package:food_user_app/features/cart/domain/entities/promo.dart';

abstract class CartRepository {
  Future<Either<Failure, Cart>> getCart({int? addressId});
  Future<Either<Failure, List<CartExtraItem>>> getCartExtras({required String storeId});
  Future<Either<Failure, Cart>> addToCart({
    required String productId,
    required int quantity,
    required List<int> optionValueIds,
    String? note,
    bool selfPickup = false,
  });
  Future<Either<Failure, Cart>> updateCartItem({
    required String itemId,
    required int quantity,
  });
  Future<Either<Failure, Cart>> removeFromCart(String itemId);
  Future<Either<Failure, Cart>> clearCart();
  Future<Either<Failure, CartCouponResponseDto>> applyCoupon({
    required String code,
    required bool selfPickup,
    int? addressId,
  });
}

// ── LEGACY (C15): unused members removed from `abstract class CartRepository` ──
// Original code from HEAD, commented out. Uncomment inside the class to restore.
//   Future<Either<Failure, Promo>> applyPromo({
//     required String code,
//     required double subtotal,
//   });
//
