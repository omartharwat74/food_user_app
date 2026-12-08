import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';

import 'package:food_user_app/core/constants/app_assets.dart';
import 'package:food_user_app/core/router/route_names.dart';
import 'package:food_user_app/core/theme/app_colors.dart';
import 'package:food_user_app/core/theme/text_styles.dart';
import 'package:food_user_app/core/widgets/keyboard_dismiss_on_tap.dart';
import 'package:food_user_app/features/checkout/presentation/widgets/payment_options_section.dart';
import 'package:food_user_app/features/profile/presentation/controllers/saved_addresses_controller.dart';
import 'package:food_user_app/features/profile/presentation/controllers/saved_addresses_scope.dart';
import 'package:food_user_app/features/main/presentation/pages/main_layout.dart';
import 'package:food_user_app/core/di/injection_container.dart' as di;
import 'package:food_user_app/features/order/presentation/cubit/order_history_cubit.dart';
import 'package:food_user_app/features/wallet/presentation/cubit/wallet_cubit.dart';
import 'package:food_user_app/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:food_user_app/features/profile/presentation/bloc/profile_event.dart';
import 'package:food_user_app/core/utils/extensions/context_ext.dart';
import 'package:food_user_app/l10n/app_localizations.dart';
import 'package:food_user_app/core/errors/failures.dart';
import 'package:food_user_app/core/utils/price_extension.dart';
import 'package:food_user_app/core/widgets/app_directional_icons.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:food_user_app/features/cart/domain/entities/cart.dart';
import 'package:food_user_app/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:food_user_app/features/cart/presentation/cubit/cart_state.dart';
import 'package:food_user_app/features/payment/presentation/cubit/checkout_cubit.dart';
import 'package:food_user_app/features/payment/presentation/cubit/checkout_state.dart';
// LEGACY (L5 / Q6): only used by the stores/show fallback.
// import 'package:food_user_app/features/restaurant/domain/repositories/restaurant_repository.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({
    super.key,
    this.couponCode,
    this.initialNote,
    this.isSelfPickup = false,
    this.restaurantName,
    this.restaurantAddress,
    this.storeId,
  });

  final String? couponCode;
  final String? initialNote;
  final bool isSelfPickup;
  final String? restaurantName;
  final String? restaurantAddress;
  final String? storeId;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  CheckoutPaymentOption _paymentOption = CheckoutPaymentOption.cash;

  /// Pickup branch address passed in by the caller; the cart's own
  /// `data.store.address` (Q6 / L5) wins when present.
  String? _branchAddress;
  // LEGACY (L5 / Q6): only needed by the `stores/show` fallback below.
  // String? _branchAddressStoreId;
  // bool _isFetchingStoreAddress = false;

  /// The address id shown to the user on the last build. The order is only
  /// placed if it still matches what will be sent.
  String? _displayedAddressId;

  /// Address id the cart was last asked to be priced for, so pricing is
  /// requested once per selection change.
  int? _pricingRequestedFor;

  @override
  void initState() {
    super.initState();
    final initial = widget.restaurantAddress?.trim();
    if (initial != null && initial.isNotEmpty) {
      _branchAddress = initial;
      // LEGACY (L5 / Q6): _branchAddressStoreId = widget.storeId;
    }
    // LEGACY (L5 / Q6): GET /cart now returns data.store.address/lat/lng, so
    // the stores/show fallback is no longer called.
    // WidgetsBinding.instance.addPostFrameCallback((_) {
    //   if (!mounted) return;
    //   _fetchStoreAddressIfNeeded();
    // });
  }

  Cart? get _currentCart => context.read<CartCubit>().state.maybeWhen(
    loaded: (c, _, _) => c,
    error: (c, _, _) => c,
    orElse: () => null,
  );

  // LEGACY (L5 / Q6): store id for the stores/show fallback — unused now.
  // /// The store is always the cart's store.
  // String? _cartStoreId(Cart? cart) {
    // final id = cart?.store?.id;
    // if (id != null && id != 0) return id.toString();
    // final fromArgs = widget.storeId;
    // if (fromArgs != null && fromArgs.isNotEmpty && fromArgs != '0') {
      // return fromArgs;
    // }
    // return null;
  // }

  /// Branch address carried by the cart response itself, if any.
  String? _cartBranchAddress(Cart? cart) {
    final fromStore = cart?.store?.address?.trim();
    if (fromStore != null && fromStore.isNotEmpty) return fromStore;
    final legacy = cart?.restaurantAddress?.trim();
    if (legacy != null && legacy.isNotEmpty) return legacy;
    return null;
  }

  /// Why delivery is blocked for the selected address (OOZ / Q2).
  static String _addressIssueMessage(
    AppLocalizations l10n,
    CartAddressIssue? issue,
  ) {
    switch (issue) {
      case CartAddressIssue.outsideDeliveryArea:
        return l10n.checkoutAddressOutsideDeliveryArea;
      case CartAddressIssue.missingCoordinates:
        return l10n.checkoutAddressMissingCoordinates;
      case CartAddressIssue.notFound:
        return l10n.checkoutAddressNotFound;
      case CartAddressIssue.required:
      case null:
        return l10n.checkoutSelectAddressForDelivery;
    }
  }

  // LEGACY (L5 / Q6): stores/show fallback for the branch address — the cart
  // response carries it now (data.store.address). Kept for reference.
  // Future<void> _fetchStoreAddressIfNeeded() async {
    // final cart = _currentCart;
    // if (_cartBranchAddress(cart) != null) return;
    // final storeId = _cartStoreId(cart);
    // if (storeId == null || _isFetchingStoreAddress) return;
    // if (_branchAddressStoreId == storeId &&
        // (_branchAddress?.isNotEmpty ?? false)) {
      // return;
    // }
    // if (!di.sl.isRegistered<RestaurantRepository>()) return;
  //
    // _isFetchingStoreAddress = true;
    // final result = await di.sl<RestaurantRepository>().getStoreDetails(
      // storeId,
    // );
    // _isFetchingStoreAddress = false;
    // if (!mounted) return;
    // result.fold((_) {}, (store) {
      // final address = store.address.trim();
      // if (address.isEmpty) return;
      // setState(() {
        // _branchAddress = address;
        // _branchAddressStoreId = storeId;
      // });
    // });
  // }

  String? get _effectiveCouponCode {
    if (widget.couponCode != null && widget.couponCode!.trim().isNotEmpty) {
      return widget.couponCode!.trim();
    }
    final cartState = context.read<CartCubit>().state;
    return cartState.maybeWhen(
      loaded: (_, promo, _) => promo?.code?.trim(),
      orElse: () => null,
    );
  }

  /// Re-prices the cart whenever the selected delivery address differs from
  /// the one the cart was priced with.
  void _ensureCartPricedFor(int? addressId, Cart? cart, bool selfPickup) {
    if (selfPickup || addressId == null || cart == null) return;
    if (cart.pricedAddressId == addressId && !cart.addressRequired) return;
    if (_pricingRequestedFor == addressId) return;
    _pricingRequestedFor = addressId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CartCubit>().loadCart(addressId: addressId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final addressesController = SavedAddressesScope.of(context);
    if (!addressesController.hasLoaded && !addressesController.isLoading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        addressesController.loadAddressesIfNeeded();
      });
    }
    // Single source of truth for the delivery address: the controller's
    // local selection. Display, cart pricing and the order all read it.
    final address = addressesController.selectedAddress;
    _displayedAddressId = address?.id;
    final selectedAddressId = address == null ? null : int.tryParse(address.id);

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground(context),
      body: KeyboardDismissOnTap(
        child: SafeArea(
          bottom: false,
          child: BlocConsumer<CheckoutCubit, CheckoutState>(
            listener: (context, checkoutState) {
              checkoutState.maybeWhen(
                success: (order) {
                  // 1. Clear cart locally
                  context.read<CartCubit>().clearLocalCart();

                  // 2. If wallet payment, refresh wallet
                  if (_paymentOption == CheckoutPaymentOption.wallet ||
                      order.paymentMethod == 'wallet') {
                    try {
                      if (context.mounted) {
                        context.read<WalletCubit>().loadWallet();
                      }
                    } catch (_) {}
                    try {
                      if (context.mounted) {
                        context.read<ProfileBloc>().add(const GetProfileEvent());
                      }
                    } catch (_) {}
                  }

                  // 3. Show success message from server
                  final successMsg = order.message?.isNotEmpty == true
                      ? order.message!
                      : context.l10n.orderCreatedSuccess;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(successMsg),
                      backgroundColor: Colors.green,
                    ),
                  );

                  // 4. Update orders list and refresh in background
                  try {
                    di.sl<OrderHistoryCubit>().updateOrder(order);
                    di.sl<OrderHistoryCubit>().refreshOrders();
                  } catch (_) {}

                  // 5. Switch to Orders tab (index 2) and navigate to Order Details screen for this order
                  MainLayout.globalKey.currentState?.changeIndex(2);
                  context.pushReplacement(
                    RouteNames.orderDetailFor(order.id.toString()),
                    extra: order,
                  );
                },
                error: (message) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(message),
                      backgroundColor: AppColors.error,
                    ),
                  );
                  // POST /orders runs the same address check as the cart
                  // (Q2): re-price so the screen shows why and blocks paying.
                  final issue = CartAddressIssue.fromFailure(
                    ServerFailure(message),
                  );
                  if (issue != null) {
                    _pricingRequestedFor = null;
                    context.read<CartCubit>().loadCart(
                      addressId: int.tryParse(_displayedAddressId ?? ''),
                    );
                  }
                },
                orElse: () {},
              );
            },
            builder: (context, checkoutState) {
              final isPlacingOrder = checkoutState.maybeWhen(
                loading: () => true,
                orElse: () => false,
              );

              return BlocBuilder<CartCubit, CartState>(
                builder: (context, cartState) {
                  final cart = cartState.maybeWhen(
                    loaded: (c, _, _) => c,
                    error: (c, _, _) => c,
                    orElse: () => null,
                  );
                  final isCartLoading = cartState.maybeWhen(
                    loading: () => true,
                    orElse: () => false,
                  );
                  final effectiveSelfPickup =
                      (cart?.isSelfPickup == true) || widget.isSelfPickup;
                  _ensureCartPricedFor(
                    selectedAddressId,
                    cart,
                    effectiveSelfPickup,
                  );

                  // Delivery can only be ordered once the server priced it
                  // for the address shown on screen.
                  final deliveryReady =
                      selectedAddressId != null &&
                      cart != null &&
                      !cart.addressRequired &&
                      cart.deliveryFee != null &&
                      cart.pricedAddressId == selectedAddressId;
                  final canPlaceOrder =
                      !isPlacingOrder &&
                      !isCartLoading &&
                      (effectiveSelfPickup || deliveryReady);

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          16,
                          20,
                          16,
                          0,
                        ),
                        child: _CheckoutHeader(title: l10n.checkoutTitle),
                      ),
                      const SizedBox(height: 20),
                      Expanded(
                        child: SingleChildScrollView(
                          physics: const ClampingScrollPhysics(),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            16,
                            0,
                            16,
                            24,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (effectiveSelfPickup) ...[
                                const _SelfPickupBanner(),
                                const SizedBox(height: 16),
                                _BranchAddressSection(
                                  address: _cartBranchAddress(cart) ??
                                      _branchAddress,
                                ),
                                const SizedBox(height: 16),
                              ] else ...[
                                _CurrentAddressCard(
                                  address: address?.fullAddress
                                              .trim()
                                              .isNotEmpty ==
                                          true
                                      ? address!.fullAddress.trim()
                                      : (address?.title(
                                              Localizations.localeOf(context),
                                            ) ??
                                            l10n.deliveryAddress),
                                  onChange: _changeAddress,
                                ),
                                if (address == null ||
                                    cart?.addressRequired == true) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    address == null
                                        ? l10n.checkoutSelectAddressForDelivery
                                        : _addressIssueMessage(
                                            l10n,
                                            cart?.addressIssue,
                                          ),
                                    style: AppTextStyles.caption(context)
                                        .copyWith(
                                          color: AppColors.error,
                                          fontSize: 12,
                                        ),
                                  ),
                                ],
                                const SizedBox(height: 16),
                              ],
                              PaymentOptionsSection(
                                selectedOption: _paymentOption,
                                onChanged: _handlePaymentOptionSelected,
                              ),
                            ],
                          ),
                        ),
                      ),
                      _CheckoutBottomBar(
                        label: l10n.checkoutConfirmOrder,
                        isLoading: isPlacingOrder,
                        isSelfPickup: effectiveSelfPickup,
                        onTap: canPlaceOrder
                            ? () => _submitOrder(addressesController)
                            : null,
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }

  void _handlePaymentOptionSelected(CheckoutPaymentOption option) {
    if (option == CheckoutPaymentOption.card ||
        option == CheckoutPaymentOption.newCard) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.comingSoon),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() => _paymentOption = option);
  }

  void _submitOrder(SavedAddressesController addressesController) {
    final cart = _currentCart;
    final effectiveSelfPickup =
        (cart?.isSelfPickup == true) || widget.isSelfPickup;

    int? addressId;
    if (!effectiveSelfPickup) {
      final selected = addressesController.selectedAddress;
      addressId = selected == null ? null : int.tryParse(selected.id);
      if (addressId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.l10n.pleaseSelectDeliveryAddress),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }
      // Never order for an address other than the one on screen, or with a
      // delivery fee priced for a different address.
      if (selected!.id != _displayedAddressId ||
          cart?.pricedAddressId != addressId ||
          cart?.addressRequired == true) {
        _pricingRequestedFor = null;
        setState(() {});
        context.read<CartCubit>().loadCart(addressId: addressId);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n.checkoutAddressChangedReview)),
        );
        return;
      }
    }

    final paymentMethod =
        _paymentOption == CheckoutPaymentOption.wallet ? 'wallet' : 'cash';

    final rawNote = widget.initialNote?.trim();
    final note = (rawNote != null && rawNote.isNotEmpty) ? rawNote : null;

    context.read<CheckoutCubit>().checkout(
      paymentMethod: paymentMethod,
      addressId: addressId,
      selfPickup: effectiveSelfPickup,
      couponCode: _effectiveCouponCode,
      note: note,
    );
  }

  Future<void> _changeAddress() async {
    await context.push<Object?>(RouteNames.addressSelection);
    if (!mounted) return;
    // The selection screen updates the shared selection; re-price the cart
    // for whatever is selected now.
    final addressesController = SavedAddressesScope.of(context);
    await addressesController.loadAddresses();
    if (!mounted) return;
    final selectedId = addressesController.selectedAddressId;
    final addressId = selectedId == null ? null : int.tryParse(selectedId);
    if (addressId != null) {
      _pricingRequestedFor = addressId;
      await context.read<CartCubit>().loadCart(addressId: addressId);
    }
    if (mounted) setState(() {});
  }
}

class _CheckoutHeader extends StatelessWidget {
  const _CheckoutHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 28,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => context.pop(),
              child: SizedBox(
                width: 28,
                height: 28,
                child: Icon(
                  AppDirectionalIcons.backChevron(context),
                  size: 28,
                  color: AppColors.onSurface(context),
                ),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.start,
              style: AppTextStyles.appBarTitle(context).copyWith(
                color: AppColors.onSurface(context),
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CurrentAddressCard extends StatelessWidget {
  const _CurrentAddressCard({required this.address, required this.onChange});

  final String address;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: AppColors.surfaceCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border(context), width: 0.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 0),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.selectedLocation,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.start,
                        style: AppTextStyles.body(context).copyWith(
                          color: AppColors.onSurface(context),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SvgPicture.asset(
                            AppAssets.addressLocationIcon,
                            width: 16,
                            height: 16,
                            colorFilter: const ColorFilter.mode(
                              AppColors.primary,
                              BlendMode.srcIn,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.start,
                              style: AppTextStyles.caption(context).copyWith(
                                color: AppColors.paragraph(context),
                                fontSize: 12,
                                fontWeight: FontWeight.w400,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onChange,
                  child: Text(
                    l10n.checkoutChangeAddress,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: AppTextStyles.textLink(context).copyWith(
                      color: AppColors.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      height: 1.25,
                      decoration: TextDecoration.underline,
                      decorationColor: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const Expanded(child: _MapStrip()),
        ],
      ),
    );
  }
}

class _MapStrip extends StatelessWidget {
  const _MapStrip();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Image.asset(AppAssets.addressMapPreview, fit: BoxFit.cover),
        ),
        Positioned.fill(
          child: ColoredBox(color: AppColors.black.withValues(alpha: 0.20)),
        ),
      ],
    );
  }
}

class _CheckoutBottomBar extends StatefulWidget {
  const _CheckoutBottomBar({
    required this.label,
    required this.onTap,
    this.isLoading = false,
    this.isSelfPickup = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool isLoading;
  final bool isSelfPickup;

  @override
  State<_CheckoutBottomBar> createState() => _CheckoutBottomBarState();
}

class _CheckoutBottomBarState extends State<_CheckoutBottomBar> {
  bool isSummaryExpanded = false;

  Widget _buildSummaryRow(BuildContext context, String title, String value) {
    final textColor = Theme.of(context).textTheme.bodyLarge?.color ??
        AppColors.onSurface(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              color: textColor,
              fontSize: 14,
              fontFamily: 'Expo Arabic',
              fontWeight: FontWeight.w500,
              height: 1.30,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: textColor,
              fontSize: 14,
              fontFamily: 'Expo Arabic',
              fontWeight: FontWeight.w500,
              height: 1.30,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.of(context).padding.bottom;
    final barBgColor = Theme.of(context).bottomSheetTheme.backgroundColor ??
        Theme.of(context).scaffoldBackgroundColor;
    final onSurfaceColor = Theme.of(context).textTheme.bodyLarge?.color ??
        AppColors.onSurface(context);
    final l10n = context.l10n;

    return BlocBuilder<CartCubit, CartState>(
      builder: (context, state) {
        final cart = state.maybeWhen(
          loaded: (cart, promo, _) => cart,
          error: (cart, promo, message) => cart,
          orElse: () => null,
        );

        final isPickup =
            (cart?.isSelfPickup == true) || widget.isSelfPickup;
        final subtotal = cart?.subtotal ?? 0.0;
        // Null = not priced yet (no address / loading): shown as "—", never 0.
        final deliveryFee = cart?.deliveryFee;
        final tax = cart?.tax ?? 0.0;
        final discount = cart?.discount ?? 0.0;
        final total = cart?.total ?? 0.0;

        return Container(
          width: double.infinity,
          padding: EdgeInsetsDirectional.fromSTEB(
            16,
            16,
            16,
            bottomSafe > 0 ? bottomSafe : 16,
          ),
          decoration: BoxDecoration(
            color: barBgColor,
            boxShadow: [
              BoxShadow(
                color: AppColors.shadow.withValues(alpha: 0.08),
                blurRadius: 4,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                child: isSummaryExpanded
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.orderSummary,
                            style: TextStyle(
                              color: onSurfaceColor,
                              fontSize: 16,
                              fontFamily: 'Expo Arabic',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          _buildSummaryRow(
                            context,
                            l10n.orderValue,
                            l10n.priceWithCurrency(subtotal.toFormattedPrice()),
                          ),
                          !isPickup
                              ? _buildSummaryRow(
                                  context,
                                  l10n.delivery,
                                  deliveryFee == null
                                      ? '—'
                                      : l10n.priceWithCurrency(
                                          deliveryFee.toFormattedPrice(),
                                        ),
                                )
                              : const SizedBox.shrink(),
                          _buildSummaryRow(
                            context,
                            l10n.tax,
                            l10n.priceWithCurrency(tax.toFormattedPrice()),
                          ),
                          _buildSummaryRow(
                            context,
                            l10n.discount,
                            l10n.priceWithCurrency(discount.toFormattedPrice()),
                          ),
                          Divider(
                            color: AppColors.border(context),
                            thickness: 0.5,
                            height: 16,
                          ),
                        ],
                      )
                    : const SizedBox.shrink(),
              ),
              InkWell(
                onTap: () {
                  setState(() {
                    isSummaryExpanded = !isSummaryExpanded;
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${l10n.total} ${l10n.priceWithCurrency(total.toFormattedPrice())}',
                        style: TextStyle(
                          color: onSurfaceColor,
                          fontSize: 16,
                          fontFamily: 'Expo Arabic',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Icon(
                        isSummaryExpanded
                            ? Icons.keyboard_arrow_down
                            : Icons.keyboard_arrow_up,
                        color: Theme.of(context).iconTheme.color ??
                            onSurfaceColor,
                        size: 24,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.isLoading ? null : widget.onTap,
                child: Container(
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: widget.isLoading
                        ? AppColors.primary.withValues(alpha: 0.6)
                        : AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: widget.isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              Colors.white,
                            ),
                          ),
                        )
                      : Text(
                          widget.label,
                          style: AppTextStyles.primaryButtonLabel.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            height: 1.25,
                          ),
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SelfPickupBanner extends StatelessWidget {
  const _SelfPickupBanner();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColors.border(context),
          width: 0.5,
        ),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x142C2B2B),
                  blurRadius: 4,
                  offset: Offset(0, 0),
                ),
              ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            AppAssets.pickupBanner,
            width: 88,
            height: 88,
            fit: BoxFit.contain,
          ),
          const SizedBox(height: 12),
          RichText(
            textAlign: TextAlign.center,
            text: TextSpan(
              style: AppTextStyles.body(context).copyWith(
                color: AppColors.onSurface(context),
                fontSize: 14,
                fontWeight: FontWeight.w600,
                fontFamily: 'ExpoArabic',
              ),
              children: [
                TextSpan(text: l10n.pickupBannerTitlePart1),
                TextSpan(
                  text: l10n.pickupBannerTitlePart2,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.pickupBannerSubtitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.caption(context).copyWith(
              color: AppColors.paragraph(context),
              fontSize: 12,
              fontWeight: FontWeight.w400,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _BranchAddressSection extends StatelessWidget {
  const _BranchAddressSection({this.address});

  final String? address;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final hasAddress = address != null && address!.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.branchAddressTitle,
          textAlign: TextAlign.start,
          style: AppTextStyles.heading4(context).copyWith(
            color: AppColors.onSurface(context),
            fontSize: 15,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2.0),
              child: SvgPicture.asset(
                AppAssets.addressLocationIcon,
                width: 16,
                height: 16,
                colorFilter: ColorFilter.mode(
                  AppColors.paragraph(context),
                  BlendMode.srcIn,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: hasAddress
                  ? Text(
                      address!,
                      textAlign: TextAlign.start,
                      style: AppTextStyles.caption(context).copyWith(
                        color: AppColors.paragraph(context),
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        height: 1.3,
                      ),
                    )
                  : Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Container(
                        width: 120,
                        height: 12,
                        decoration: BoxDecoration(
                          color: AppColors.border(context),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ],
    );
  }
}
