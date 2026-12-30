import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:food_user_app/core/di/injection_container.dart';
import 'package:food_user_app/core/services/snackbar_service.dart';
// LEGACY (OOZ): import 'package:food_user_app/core/errors/failures.dart'; (only the commented _isAddressRequired used it)
import 'package:food_user_app/core/usecases/usecase.dart';
import 'package:food_user_app/features/profile/presentation/controllers/saved_addresses_controller.dart';
import 'package:food_user_app/features/cart/data/models/cart_coupon_response_dto.dart';
import 'package:food_user_app/features/cart/domain/entities/cart.dart';
import 'package:food_user_app/features/cart/domain/entities/cart_item.dart';
import 'package:food_user_app/features/cart/domain/entities/promo.dart';
import 'package:food_user_app/features/cart/domain/usecases/add_to_cart_usecase.dart';
import 'package:food_user_app/features/cart/domain/usecases/clear_cart_usecase.dart';
import 'package:food_user_app/features/cart/domain/usecases/get_cart_usecase.dart';
import 'package:food_user_app/features/cart/domain/usecases/remove_from_cart_usecase.dart';
import 'package:food_user_app/features/cart/domain/usecases/update_cart_item_usecase.dart';
import 'package:food_user_app/features/checkout/domain/usecases/apply_promo_usecase.dart';

import 'cart_state.dart';

class CartCubit extends Cubit<CartState> {
  final GetCartUseCase getCartUseCase;
  final AddToCartUseCase addToCartUseCase;
  final UpdateCartItemUseCase updateCartItemUseCase;
  final RemoveFromCartUseCase removeFromCartUseCase;
  final ClearCartUseCase clearCartUseCase;
  final ApplyPromoUseCase applyPromoUseCase;
  final SnackbarService _snackbarService;

  /// The delivery address currently chosen by the user (local selection, see
  /// [SavedAddressesController.selectedAddressId]). Sent with every
  /// `GET /cart` so delivery is priced for the address the order will use.
  final int? Function() _selectedAddressId;

  /// Remembers the addressId used when a promo code was last applied, in case
  /// `SavedAddressesController.selectedAddressId` is null (e.g. fallback to first address).
  int? _lastPromoAddressId;

  CartCubit({
    required this.getCartUseCase,
    required this.addToCartUseCase,
    required this.updateCartItemUseCase,
    required this.removeFromCartUseCase,
    required this.clearCartUseCase,
    required this.applyPromoUseCase,
    SnackbarService? snackbarService,
    int? Function()? selectedAddressId,
  })  : _snackbarService = snackbarService ?? sl<SnackbarService>(),
        _selectedAddressId = selectedAddressId ?? _defaultSelectedAddressId,
        super(const CartState.initial());

  static int? _defaultSelectedAddressId() {
    if (!sl.isRegistered<SavedAddressesController>()) return null;
    final id = sl<SavedAddressesController>().selectedAddressId;
    return id == null ? null : int.tryParse(id);
  }

  /// Loads the cart priced for [addressId] (defaults to the selected
  /// address). On failure the current items are kept: a pricing error must
  /// never make a full cart look empty.
  Future<void> loadCart({int? addressId}) async {
    final previousCart = state.maybeWhen(
      loaded: (cart, _, _) => cart,
      error: (cart, _, _) => cart,
      orElse: () => null,
    );
    final previousPromo = state.maybeWhen(
      loaded: (_, promo, _) => promo,
      error: (_, promo, _) => promo,
      orElse: () => null,
    );
    if (previousCart == null || previousCart.items.isEmpty) {
      emit(const CartState.loading());
    }

    final effectiveAddressId = addressId ?? _selectedAddressId();
    final result = await getCartUseCase(
      GetCartParams(addressId: effectiveAddressId),
    );
    if (isClosed) return;
    if (result.isLeft()) {
      final failure = result.fold((f) => f, (_) => throw StateError('unreachable'));
      final keptCart = previousCart ?? const Cart.empty();
      final issue = CartAddressIssue.fromFailure(
        failure,
        sentAddressId: effectiveAddressId,
      );
      if (issue != null) {
        emit(
          CartState.loaded(
            cart: keptCart.copyWith(
              addressRequired: true,
              addressIssue: issue,
              // Priced for this address = "checked" for it, even if refused.
              pricedAddressId: effectiveAddressId,
              clearDeliveryFee: true,
            ),
            appliedPromo: previousPromo,
          ),
        );
        return;
      }
      emit(
        CartState.error(
          cart: keptCart,
          appliedPromo: previousPromo,
          message: failure.message,
        ),
      );
      return;
    }

    final cart = result.getOrElse(() => const Cart.empty());
    await _emitCartWithPreservedPromo(
      cart,
      previousPromo,
      addressId: effectiveAddressId,
    );
  }
  // LEGACY (OOZ): replaced by CartAddressIssue.fromFailure, which also covers
  // outside-delivery-area / missing coordinates / address not found (Q2).
  // /// 422 `cart_address_required`: delivery cart with no address to price.
  // static bool _isAddressRequired(Failure failure, int? sentAddressId) {
  //   if (failure is! ValidationFailure) return false;
  //   final haystack =
  //       '${failure.message} ${failure.errors ?? const {}}'.toLowerCase();
  //   return haystack.contains('cart_address_required') || sentAddressId == null;
  // }

  Future<void> addItem({
    required String productId,
    required int quantity,
    required List<int> optionValueIds,
    String? note,
    bool? isPickupIntent,
  }) async {
    final currentCart = state.maybeWhen(
      loaded: (cart, promo, _) => cart,
      error: (cart, promo, message) => cart,
      orElse: () => const Cart.empty(),
    );
    final currentPromo = state.maybeWhen(
      loaded: (cart, promo, _) => promo,
      error: (cart, promo, message) => promo,
      orElse: () => null,
    );

    final bool effectiveSelfPickup = currentCart.items.isNotEmpty
        ? currentCart.isSelfPickup
        : (isPickupIntent ?? false);

    final resolvedProductId = int.tryParse(productId);
    emit(
      CartState.loaded(
        cart: currentCart,
        appliedPromo: currentPromo,
        updatingProductId: resolvedProductId,
      ),
    );

    final result = await addToCartUseCase(
      AddToCartParams(
        productId: productId,
        quantity: quantity,
        optionValueIds: optionValueIds,
        note: note,
        selfPickup: effectiveSelfPickup,
      ),
    );

    if (isClosed) return;

    if (result.isLeft()) {
      final failure = result.fold((f) => f, (_) => throw StateError('unreachable'));
      final msg = failure.message.toLowerCase();
      if (msg.contains('cart_store_conflict') ||
          msg.contains('السلة تحتوي منتجات من متجر آخر') ||
          msg.contains('another store') ||
          msg.contains('different store') ||
          msg.contains('من متجر آخر')) {
        emit(
          CartState.conflict(
            cart: currentCart,
            newRestaurantId: '',
            menuItemId: productId,
            name: '',
            price: 0,
            quantity: quantity,
            selectedModifiers: optionValueIds
                .map((id) => {'option_id': id.toString()})
                .toList(),
            notes: note,
          ),
        );
        return;
      }

      emit(
        CartState.error(
          cart: currentCart,
          appliedPromo: currentPromo,
          message: failure.message,
        ),
      );
      return;
    }

    final serverCart = result.getOrElse(() => currentCart);
    await _emitCartWithPreservedPromo(serverCart, currentPromo);
  }

  Future<void> clearAndAddToCart({
    required String restaurantId,
    required String menuItemId,
    required String name,
    required int price,
    required int quantity,
    List<Map<String, dynamic>>? selectedModifiers,
    String? notes,
    bool? isPickupIntent,
  }) async {
    final currentCart = state.maybeWhen(
      loaded: (cart, promo, _) => cart,
      error: (cart, promo, message) => cart,
      orElse: () => const Cart.empty(),
    );
    final currentPromo = state.maybeWhen(
      loaded: (cart, promo, _) => promo,
      error: (cart, promo, message) => promo,
      orElse: () => null,
    );

    emit(const CartState.loading());
    final clearResult = await clearCartUseCase(NoParams());
    if (isClosed) return;

    await clearResult.fold(
      (failure) async {
        if (isClosed) return;
        emit(
          CartState.error(
            cart: currentCart,
            appliedPromo: currentPromo,
            message: failure.message,
          ),
        );
      },
      (_) async {
        if (isClosed) return;
        emit(const CartState.loaded(cart: Cart.empty(), appliedPromo: null));
        // Extract optionValueIds from selectedModifiers
        final List<int> optionValueIds = [];
        if (selectedModifiers != null) {
          for (final mod in selectedModifiers) {
            final optionId = mod['option_id'];
            if (optionId != null) {
              final parsed = int.tryParse(optionId.toString());
              if (parsed != null) optionValueIds.add(parsed);
            }
          }
        }
        await addItem(
          productId: menuItemId,
          quantity: quantity,
          optionValueIds: optionValueIds,
          note: notes,
          isPickupIntent: isPickupIntent,
        );
      },
    );
  }

  Future<void> updateItemQuantity(
    String itemId,
    int newQuantity, {
    int? productId,
  }) async {
    final currentCart = state.maybeWhen(
      loaded: (cart, promo, _) => cart,
      error: (cart, promo, message) => cart,
      orElse: () => const Cart.empty(),
    );
    final currentPromo = state.maybeWhen(
      loaded: (cart, promo, _) => promo,
      error: (cart, promo, message) => promo,
      orElse: () => null,
    );

    final resolvedProductId = productId ??
        int.tryParse(
          currentCart.items
              .firstWhere(
                (item) => item.id == itemId,
                orElse: () => const CartItem(id: '', name: '', price: 0),
              )
              .menuItemId,
        ) ??
        int.tryParse(itemId);

    // Targeted soft loading: retain current cart and mark this product as updating
    emit(
      CartState.loaded(
        cart: currentCart,
        appliedPromo: currentPromo,
        updatingProductId: resolvedProductId,
      ),
    );

    final result = newQuantity <= 0
        ? await removeFromCartUseCase(itemId)
        : await updateCartItemUseCase(
            UpdateCartItemParams(itemId: itemId, quantity: newQuantity),
          );

    if (isClosed) return;

    if (result.isLeft()) {
      final failure = result.fold((f) => f, (_) => throw StateError('unreachable'));
      _snackbarService.showTopError(failure.message);
      emit(
        CartState.loaded(
          cart: currentCart,
          appliedPromo: currentPromo,
          updatingProductId: null,
        ),
      );
      return;
    }

    final serverCart = result.getOrElse(() => currentCart);
    await _emitCartWithPreservedPromo(serverCart, currentPromo);
  }

  Future<void> removeItem(String itemId, {int? productId}) async {
    await updateItemQuantity(itemId, 0, productId: productId);
  }

  /// `DELETE /cart`. The local cart is only replaced once the server
  /// confirms, using the empty cart it returns; on failure the items stay.
  Future<void> clearCart() async {
    final currentCart = state.maybeWhen(
      loaded: (cart, promo, _) => cart,
      error: (cart, promo, message) => cart,
      orElse: () => const Cart.empty(),
    );
    final currentPromo = state.maybeWhen(
      loaded: (cart, promo, _) => promo,
      error: (cart, promo, message) => promo,
      orElse: () => null,
    );

    // Nothing to clear, or a request is already running: never send twice.
    if (currentCart.items.isEmpty) return;
    final isBusy = state.maybeWhen(
      loaded: (_, _, updatingId) => updatingId != null,
      orElse: () => false,
    );
    if (isBusy) return;

    // Soft loading: keep the items on screen while the request runs. `-1` is
    // the "no single product" marker already used for cart-wide operations.
    emit(
      CartState.loaded(
        cart: currentCart,
        appliedPromo: currentPromo,
        updatingProductId: -1,
      ),
    );

    final result = await clearCartUseCase(NoParams());
    if (isClosed) return;
    result.fold(
      (failure) => emit(
        CartState.error(
          cart: currentCart,
          appliedPromo: currentPromo,
          message: failure.message,
        ),
      ),
      (serverCart) {
        _lastPromoAddressId = null;
        emit(CartState.loaded(cart: serverCart, appliedPromo: null));
      },
    );
  }

  void clearLocalCart() {
    _lastPromoAddressId = null;
    emit(const CartState.loaded(cart: Cart.empty(), appliedPromo: null));
  }

  Future<bool> applyPromoCode(
    String code, {
    bool selfPickup = false,
    int? addressId,
  }) async {
    final currentCart = state.maybeWhen(
      loaded: (cart, promo, _) => cart,
      error: (cart, promo, message) => cart,
      orElse: () => const Cart.empty(),
    );
    final currentPromo = state.maybeWhen(
      loaded: (cart, promo, _) => promo,
      error: (cart, promo, message) => promo,
      orElse: () => null,
    );

    if (currentCart.items.isEmpty) {
      emit(
        CartState.error(
          cart: currentCart,
          appliedPromo: currentPromo,
          message: 'السلة فارغة',
        ),
      );
      return false;
    }

    emit(CartState.loaded(
      cart: currentCart,
      appliedPromo: currentPromo,
      updatingProductId: -1,
    ));

    final result = await applyPromoUseCase(
      ApplyPromoParams(
        code: code,
        subtotal: currentCart.subtotal,
        selfPickup: selfPickup,
        addressId: addressId,
      ),
    );

    if (isClosed) return false;

    return result.fold(
      (failure) {
        emit(
          CartState.error(
            cart: currentCart,
            appliedPromo: currentPromo,
            message: failure.message,
          ),
        );
        return false;
      },
      (couponDto) {
        _lastPromoAddressId = selfPickup ? null : addressId;
        final applied = _applyCouponDtoToCart(
          currentCart,
          couponDto,
          code,
          selfPickup: selfPickup,
        );
        emit(CartState.loaded(cart: applied.$1, appliedPromo: applied.$2));
        return true;
      },
    );
  }

  /// Re-applies [promoToPreserve] on top of [serverCart] because `/cart/coupon`
  /// is preview-only and `GET /cart` / cart mutations return un-discounted figures.
  Future<void> _emitCartWithPreservedPromo(
    Cart serverCart,
    Promo? promoToPreserve, {
    int? addressId,
  }) async {
    if (serverCart.items.isEmpty) {
      emit(CartState.loaded(cart: serverCart, appliedPromo: null));
      return;
    }

    if (serverCart.couponCode != null && serverCart.couponCode!.isNotEmpty) {
      emit(
        CartState.loaded(
          cart: serverCart,
          appliedPromo: Promo(
            code: serverCart.couponCode,
            discountAmount: serverCart.couponDiscount,
            total: serverCart.total,
          ),
        ),
      );
      return;
    }

    final promoCode = promoToPreserve?.code?.trim();
    if (promoCode == null || promoCode.isEmpty) {
      emit(CartState.loaded(cart: serverCart));
      return;
    }

    final effectiveSelfPickup = serverCart.isSelfPickup;
    final effectiveAddressId = effectiveSelfPickup
        ? null
        : (addressId ??
            serverCart.pricedAddressId ??
            _selectedAddressId() ??
            _lastPromoAddressId);

    // Show updated cart items immediately while re-calculating the preview coupon.
    emit(
      CartState.loaded(
        cart: serverCart,
        appliedPromo: promoToPreserve,
        updatingProductId: -1,
      ),
    );

    final result = await applyPromoUseCase(
      ApplyPromoParams(
        code: promoCode,
        subtotal: serverCart.subtotal,
        selfPickup: effectiveSelfPickup,
        addressId: effectiveAddressId,
      ),
    );
    if (isClosed) return;

    result.fold(
      (_) => emit(CartState.loaded(cart: serverCart, appliedPromo: null)),
      (couponDto) {
        final applied = _applyCouponDtoToCart(
          serverCart,
          couponDto,
          promoCode,
          selfPickup: effectiveSelfPickup,
        );
        emit(CartState.loaded(cart: applied.$1, appliedPromo: applied.$2));
      },
    );
  }

  (Cart, Promo) _applyCouponDtoToCart(
    Cart baseCart,
    CartCouponResponseDto couponDto,
    String fallbackCode, {
    required bool selfPickup,
  }) {
    final promo = couponDto.toPromo();
    final effectiveSubtotal = couponDto.subtotal ?? baseCart.subtotal;
    final effectiveDelivery =
        couponDto.deliveryFee ?? (selfPickup ? 0.0 : baseCart.deliveryFee);
    final effectiveTax = couponDto.tax ?? baseCart.tax;
    final effectiveOfferDiscount =
        couponDto.offerDiscount ?? baseCart.offerDiscount;
    final effectiveCouponDiscount =
        couponDto.couponDiscount ?? promo.discountAmount;
    final effectiveDiscount = effectiveOfferDiscount + effectiveCouponDiscount;
    final fallbackTotal =
        effectiveSubtotal +
        (effectiveDelivery ?? 0.0) +
        effectiveTax -
        effectiveDiscount;

    final updatedCart = baseCart.copyWith(
      subtotal: effectiveSubtotal,
      deliveryFee: effectiveDelivery,
      tax: effectiveTax,
      offerDiscount: effectiveOfferDiscount,
      couponDiscount: effectiveCouponDiscount,
      discount: effectiveDiscount > 0 ? effectiveDiscount : baseCart.discount,
      total: promo.total > 0
          ? promo.total
          : (fallbackTotal > 0 ? fallbackTotal : 0.0),
      couponCode: promo.code ?? fallbackCode,
    );
    return (updatedCart, promo);
  }

  /// Removes the currently applied preview coupon and restores cart totals.
  void removePromoCode() {
    _lastPromoAddressId = null;
    final currentCart = state.maybeWhen(
      loaded: (cart, _, _) => cart,
      error: (cart, _, _) => cart,
      orElse: () => null,
    );
    if (currentCart == null) return;

    final restoredTotal = currentCart.deliveryFee == null
        ? (currentCart.total + currentCart.couponDiscount)
        : (currentCart.subtotal +
            currentCart.deliveryFee! +
            currentCart.tax -
            currentCart.offerDiscount);

    final updatedCart = currentCart.copyWith(
      couponDiscount: 0.0,
      discount: currentCart.offerDiscount,
      total: restoredTotal > 0 ? restoredTotal : 0.0,
      clearCouponCode: true,
    );
    emit(CartState.loaded(cart: updatedCart, appliedPromo: null));
  }

  void setSelfPickup(bool selfPickup) {
    state.maybeWhen(
      loaded: (cart, promo, updatingId) {
        final newDeliveryFee = selfPickup ? 0.0 : cart.deliveryFee;
        // Unknown delivery fee: keep the server total rather than assume 0.
        final newTotal = newDeliveryFee == null
            ? cart.total
            : cart.subtotal + newDeliveryFee + cart.tax - cart.discount;
        emit(
          CartState.loaded(
            cart: cart.copyWith(
              deliveryFee: newDeliveryFee,
              clearDeliveryFee: newDeliveryFee == null,
              total: newTotal > 0 ? newTotal : 0.0,
              isSelfPickup: selfPickup,
            ),
            appliedPromo: promo,
            updatingProductId: updatingId,
          ),
        );
      },
      orElse: () {},
    );
  }
}
