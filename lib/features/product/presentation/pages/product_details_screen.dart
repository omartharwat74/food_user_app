import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:food_user_app/features/cart/presentation/cubit/cart_state.dart';

import 'package:food_user_app/features/cart/presentation/cubit/cart_cubit.dart';

import 'package:food_user_app/core/constants/app_assets.dart';
import 'package:food_user_app/core/theme/app_colors.dart';
import 'package:food_user_app/core/theme/text_styles.dart';
import 'package:food_user_app/core/widgets/app_media.dart';
import 'package:food_user_app/features/restaurant/domain/entities/menu_item.dart';
import 'package:food_user_app/features/restaurant/presentation/cubit/product_detail_cubit.dart';
import 'package:food_user_app/features/restaurant/presentation/cubit/product_detail_state.dart';
import 'package:food_user_app/l10n/app_localizations.dart';
import 'package:food_user_app/core/utils/price_extension.dart';
import 'package:food_user_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:food_user_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:food_user_app/core/di/injection_container.dart';
import 'package:food_user_app/core/widgets/guest_gate_bottom_sheet.dart';
import 'package:food_user_app/core/widgets/top_snackbar.dart';
import 'package:food_user_app/features/cart/domain/entities/cart_extra_item.dart';
import 'package:food_user_app/features/cart/presentation/cubit/cart_extras_cubit.dart';
import 'package:food_user_app/features/product/presentation/widgets/product_extras_section.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({
    required this.item,
    this.storeId,
    this.isPickupIntent = false,
    this.isStoreOpen = true,
    this.storeAvailability,
    super.key,
  });

  final MenuItem item;
  final String? storeId;
  final bool isPickupIntent;
  final bool isStoreOpen;
  final String? storeAvailability;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  int _quantity = 1;
  final Map<String, Set<String>> _selectedOptions = {};
  String _notes = '';
  bool _hasInitializedDefaults = false;
  bool _isSubmittingMainItem = false;
  bool _awaitingClearBeforeAdd = false;
  final Map<int, int> _selectedExtras = {};
  final Map<int, CartExtraItem> _selectedExtraItems = {};
  final List<MapEntry<int, int>> _pendingExtrasToAdd = [];
  int? _inFlightExtraProductId;
  CartExtrasCubit? _cartExtrasCubit;

  @override
  void initState() {
    super.initState();
    if (sl.isRegistered<CartExtrasCubit>()) {
      _cartExtrasCubit = sl<CartExtrasCubit>();
      final initialStoreId = widget.storeId ?? widget.item.storeId;
      if (initialStoreId != null && initialStoreId.isNotEmpty) {
        _cartExtrasCubit!.loadExtras(initialStoreId);
      }
    }
  }

  @override
  void dispose() {
    _cartExtrasCubit?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    final content = BlocConsumer<ProductDetailCubit, ProductDetailState>(
      listener: (context, state) {
        state.maybeWhen(
          loaded: (p) {
            final sId = widget.storeId ?? p.storeId ?? widget.item.storeId;
            if (sId != null && sId.isNotEmpty) {
              _cartExtrasCubit?.loadExtras(sId);
            }
          },
          orElse: () {},
        );
      },
      builder: (context, state) {
        // Use the loaded product if available, otherwise fallback to the summary item passed in
        final product = state.maybeWhen(
          loaded: (p) => p,
          orElse: () => widget.item,
        );

        final storeAvail =
            (widget.storeAvailability != null &&
                widget.storeAvailability!.isNotEmpty)
            ? widget.storeAvailability!
            : (product.storeAvailability ?? '');
        final bool isBusy = storeAvail.toLowerCase() == 'busy';
        final bool storeOpen = (widget.isStoreOpen && product.isStoreOpen) || isBusy;

        final isLoading = state.maybeWhen(
          loading: () => true,
          orElse: () => false,
        );

        if (!_hasInitializedDefaults &&
            state.maybeWhen(loaded: (_) => true, orElse: () => false)) {
          for (final modifier in product.options) {
            // Fallback: If it's required OR it's a single-choice option, default to the first value
            if ((modifier.required || modifier.maxSelect == 1) &&
                modifier.values.isNotEmpty) {
              _selectedOptions[modifier.id] = {modifier.values.first.id};
            }
          }
          _hasInitializedDefaults = true;
        }

        double calculatedBasePrice = product.price;
        double addonsTotal = 0.0;

        for (final modifier in product.options) {
          final selectedOptionIds = _selectedOptions[modifier.id] ?? <String>{};
          for (final optId in selectedOptionIds) {
            final selectedOption = modifier.values.firstWhere(
              (o) => o.id == optId,
              orElse: () => modifier.values.first,
            );

            if (selectedOption.id == optId) {
              if (modifier.priceType == 'absolute') {
                // Absolute options REPLACE the base price, prioritize discounted price
                calculatedBasePrice =
                    selectedOption.priceAfterDiscount ?? selectedOption.price;
              } else {
                // Addon options ADD to the total (e.g., Extra Cheese)
                addonsTotal += selectedOption.price;
              }
            }
          }
        }

        double extrasTotal = 0.0;
        _selectedExtras.forEach((id, qty) {
          final extra = _selectedExtraItems[id];
          if (extra != null && qty > 0) {
            extrasTotal += extra.priceAfterDiscount * qty;
          }
        });

        final double unitPrice = calculatedBasePrice + addonsTotal;
        final double total = (unitPrice * _quantity) + extrasTotal;
        final cartForStock = context.watch<CartCubit>().state.maybeWhen(
          loaded: (c, _, _) => c,
          error: (c, _, _) => c,
          orElse: () => null,
        );

        final Map<int, int> cartQuantities = {};
        if (cartForStock != null) {
          for (final ci in cartForStock.items) {
            final id = ci.productId ?? int.tryParse(ci.menuItemId);
            if (id != null) {
              cartQuantities[id] = (cartQuantities[id] ?? 0) + ci.quantity;
            }
          }
        }

        final int inCartQty = cartForStock == null
            ? 0
            : cartForStock.items
            .where((i) => i.menuItemId == product.id.toString())
            .fold<int>(0, (sum, i) => sum + i.quantity);

        final int? stock = product.stockQuantity;

        final int? maxQuantity = (stock != null && stock >= 0)
            ? (stock - inCartQty < 0 ? 0 : stock - inCartQty)
            : null;

        final bool effectiveAvailable = product.available &&
            (stock == null || stock > 0) &&
            (maxQuantity == null || maxQuantity > 0);
        return BlocListener<CartCubit, CartState>(
          listenWhen: (previous, current) => previous != current,
          listener: (context, cartState) {
            cartState.maybeWhen(
              loaded: (cart, promo, updatingProductId) {
                if (_isSubmittingMainItem && updatingProductId == null) {
                  if (_awaitingClearBeforeAdd && cart.items.isEmpty) {
                    _awaitingClearBeforeAdd = false;
                    return;
                  }

                  if (_inFlightExtraProductId != null) {
                    final completedId = _inFlightExtraProductId!;
                    _inFlightExtraProductId = null;
                    _selectedExtras.remove(completedId);
                    _selectedExtraItems.remove(completedId);
                  }

                  if (_pendingExtrasToAdd.isNotEmpty) {
                    final nextExtra = _pendingExtrasToAdd.removeAt(0);
                    _inFlightExtraProductId = nextExtra.key;
                    context.read<CartCubit>().addItem(
                      productId: nextExtra.key.toString(),
                      quantity: nextExtra.value,
                      optionValueIds: const [],
                      isPickupIntent: widget.isPickupIntent,
                    );
                    return;
                  }

                  _isSubmittingMainItem = false;
                  _awaitingClearBeforeAdd = false;
                  ScaffoldMessenger.of(context).clearSnackBars();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        AppLocalizations.of(context)!.productAddedSuccessfully,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      backgroundColor: AppColors.success,
                      duration: const Duration(seconds: 3),
                    ),
                  );
                  Future.delayed(const Duration(milliseconds: 350), () {
                    if (mounted && Navigator.canPop(context)) {
                      Navigator.pop(context);
                    }
                  });
                }
              },
              error: (cart, promo, message) {
                if (_isSubmittingMainItem) {
                  _pendingExtrasToAdd.clear();
                  _inFlightExtraProductId = null;
                  _awaitingClearBeforeAdd = false;
                  setState(() => _isSubmittingMainItem = false);
                  ScaffoldMessenger.of(context).clearSnackBars();
                  showTopSnackBar(context, message, isError: true);
                }
              },
              conflict:
                  (
                    cart,
                    newRestaurantId,
                    menuItemId,
                    name,
                    price,
                    quantity,
                    modifiers,
                    notes,
                  ) {
                    if (_isSubmittingMainItem) {
                      _awaitingClearBeforeAdd = false;
                      _inFlightExtraProductId = null;
                      setState(() => _isSubmittingMainItem = false);
                    }
                    showDialog(
                      context: context,
                      builder: (ctx) => Dialog(
                        insetPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        backgroundColor: Theme.of(
                          context,
                        ).scaffoldBackgroundColor,
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                AppLocalizations.of(context)!.startNewCartTitle,
                                style: AppTextStyles.heading4(
                                  context,
                                ).copyWith(fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                AppLocalizations.of(
                                  context,
                                )!.cartConflictMessageCustom,
                                style: AppTextStyles.body(
                                  context,
                                ).copyWith(color: AppColors.paragraph(context)),
                              ),
                              const SizedBox(height: 24),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () {
                                        _pendingExtrasToAdd.clear();
                                        _inFlightExtraProductId = null;
                                        _awaitingClearBeforeAdd = false;
                                        Navigator.pop(ctx);
                                      },
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: const Size.fromHeight(48),
                                        side: BorderSide(
                                          color: AppColors.border(context),
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        AppLocalizations.of(context)!.cancel,
                                        style: AppTextStyles.buttonHeading(
                                          context,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () {
                                        Navigator.pop(ctx);
                                        _awaitingClearBeforeAdd = true;
                                        _inFlightExtraProductId = null;
                                        setState(
                                          () => _isSubmittingMainItem = true,
                                        );
                                        context
                                            .read<CartCubit>()
                                            .clearAndAddToCart(
                                              restaurantId: newRestaurantId,
                                              menuItemId: menuItemId,
                                              name: name,
                                              price: price,
                                              quantity: quantity,
                                              selectedModifiers: modifiers,
                                              notes: notes,
                                              isPickupIntent:
                                                  widget.isPickupIntent,
                                            );
                                      },
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: const Size.fromHeight(48),
                                        backgroundColor: AppColors.primary,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        elevation: 0,
                                      ),
                                      child: Text(
                                        AppLocalizations.of(context)!.start,
                                        style: AppTextStyles.buttonHeading(
                                          context,
                                        ).copyWith(color: Colors.white),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
              orElse: () {},
            );
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (Navigator.canPop(context)) Navigator.pop(context);
            },
            child: Padding(
              padding: const EdgeInsets.only(top: 20),
              child: GestureDetector(
                onTap: () {},
                child: Material(
                  color: AppColors.surfaceCard(context),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(20),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: SingleChildScrollView(
                          physics: const ClampingScrollPhysics(),
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsetsDirectional.fromSTEB(
                                  16,
                                  16,
                                  16,
                                  0,
                                ),
                                child: _ProductHeader(title: l10n.productDetailsTitle),
                              ),
                              const SizedBox(height: 20),

                    // Product Image with wavy background stripes
                    _HeroProductImage(
                      imageAsset: product.imageUrl.isNotEmpty
                          ? product.imageUrl
                          : AppAssets.productBurgerCombo,
                    ),

                    // Loading Indicator
                    if (isLoading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        child: Center(child: CircularProgressIndicator()),
                      ),

                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        16,
                        12,
                        16,
                        0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _ProductIntro(
                            product: product,
                            notes: _notes,
                            onAddNotes: _showNotesDialog,
                          ),
                          const SizedBox(height: 20),

                          // Dynamic Includes (Combo Components)
                          if (product.includes.isNotEmpty) ...[
                            Text(
                              AppLocalizations.of(context)!.mealIngredients,
                              textAlign: TextAlign.start,
                              style: AppTextStyles.heading4(context).copyWith(
                                color: AppColors.onSurface(context),
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ...product.includes.map((include) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.circle,
                                      size: 6,
                                      color: Colors.grey,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '${include.quantity}x ${include.name}',
                                      style: AppTextStyles.body(context)
                                          .copyWith(
                                            color: AppColors.onSurface(context),
                                            fontSize: 14,
                                          ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                            const SizedBox(height: 20),
                          ],

                          // Dynamic Options (Sizes, Modifiers, Addons)
                          if (product.options.isEmpty)
                            const SizedBox.shrink()
                          else
                            ...product.options.map((modifier) {
                              final modifierTitle =
                                  _formatModifierTitle(context, modifier.name);
                              final isDark =
                                  Theme.of(context).brightness == Brightness.dark;
                              final separatorColor = isDark
                                  ? const Color(0xFF262626)
                                  : const Color(0xFFE5E5E5);

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 20),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      modifierTitle,
                                      textAlign: TextAlign.start,
                                      style: AppTextStyles.heading4(context)
                                          .copyWith(
                                            color: AppColors.onSurface(context),
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            height: 1.4,
                                          ),
                                    ),
                                    const SizedBox(height: 12),
                                    ...modifier.values.asMap().entries.map((entry) {
                                      final valIndex = entry.key;
                                      final val = entry.value;
                                      final isSelected =
                                          (_selectedOptions[modifier.id] ??
                                                  <String>{})
                                              .contains(val.id);

                                      return Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (valIndex > 0)
                                            Padding(
                                              padding: const EdgeInsets.symmetric(
                                                vertical: 4,
                                              ),
                                              child: Container(
                                                width: double.infinity,
                                                decoration: ShapeDecoration(
                                                  shape: RoundedRectangleBorder(
                                                    side: BorderSide(
                                                      width: 0.50,
                                                      strokeAlign:
                                                          BorderSide
                                                              .strokeAlignOutside,
                                                      color: separatorColor,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          InkWell(
                                        onTap: () {
                                          setState(() {
                                            final current = Set<String>.from(
                                              _selectedOptions[modifier.id] ??
                                                  {},
                                            );
                                            if (modifier.maxSelect <= 1) {
                                              _selectedOptions[modifier.id] = {
                                                val.id,
                                              };
                                            } else {
                                              if (isSelected) {
                                                current.remove(val.id);
                                              } else if (current.length <
                                                  modifier.maxSelect) {
                                                current.add(val.id);
                                              }
                                              _selectedOptions[modifier.id] =
                                                  current;
                                            }
                                          });
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 4,
                                          ),
                                          child: Row(
                                            children: [
                                              if (modifier.maxSelect <= 1)
                                                SizedBox(
                                                  width: 24,
                                                  height: 24,
                                                  child: Radio<String>(
                                                    value: val.id,
                                                    groupValue:
                                                        _selectedOptions[modifier
                                                                    .id]
                                                                ?.isNotEmpty ==
                                                            true
                                                        ? _selectedOptions[modifier
                                                                  .id]!
                                                              .first
                                                        : null,
                                                    onChanged: (_) {
                                                      setState(() {
                                                        _selectedOptions[modifier
                                                            .id] = {
                                                          val.id,
                                                        };
                                                      });
                                                    },
                                                    activeColor:
                                                        AppColors.primary,
                                                    visualDensity:
                                                        VisualDensity.compact,
                                                    materialTapTargetSize:
                                                        MaterialTapTargetSize
                                                            .shrinkWrap,
                                                  ),
                                                )
                                              else
                                                _CustomAddonCheckbox(
                                                  isSelected: isSelected,
                                                  onTap: () {
                                                    setState(() {
                                                      final current =
                                                          Set<String>.from(
                                                        _selectedOptions[modifier
                                                                .id] ??
                                                            {},
                                                      );
                                                      if (isSelected) {
                                                        current.remove(
                                                          val.id,
                                                        );
                                                      } else if (current
                                                              .length <
                                                          modifier
                                                              .maxSelect) {
                                                        current.add(val.id);
                                                      }
                                                      _selectedOptions[modifier
                                                              .id] =
                                                          current;
                                                    });
                                                  },
                                                ),
                                              const SizedBox(width: 8),
                                              Text(
                                                val.name,
                                                style:
                                                    AppTextStyles.body(
                                                      context,
                                                    ).copyWith(
                                                      color:
                                                          AppColors.onSurface(
                                                            context,
                                                          ),
                                                      fontSize: 14,
                                                    ),
                                              ),
                                              const Spacer(),
                                              if (val.price > 0)
                                                if (modifier.priceType ==
                                                        'absolute' &&
                                                    val.priceAfterDiscount !=
                                                        null &&
                                                    val.priceAfterDiscount! <
                                                        val.price)
                                                  Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        AppLocalizations.of(
                                                          context,
                                                        )!.priceWithCurrency(
                                                          val.price
                                                              .toFormattedPrice(),
                                                        ),
                                                        style:
                                                            AppTextStyles.body(
                                                              context,
                                                            ).copyWith(
                                                              color:
                                                                  AppColors.paragraph(
                                                                    context,
                                                                  ),
                                                              fontSize: 12,
                                                              decoration:
                                                                  TextDecoration
                                                                      .lineThrough,
                                                            ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        '(' +
                                                            AppLocalizations.of(
                                                              context,
                                                            )!.priceWithCurrency(
                                                              val.priceAfterDiscount!
                                                                  .toFormattedPrice(),
                                                            ) +
                                                            ')',
                                                        style:
                                                            AppTextStyles.textLink(
                                                              context,
                                                            ).copyWith(
                                                              color:
                                                                  AppColors.onSurface(
                                                                    context,
                                                                  ),
                                                              fontSize: 14,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w500,
                                                            ),
                                                      ),
                                                    ],
                                                  )
                                                else
                                                  Text(
                                                    modifier.priceType ==
                                                            'addon'
                                                        ? '(+' +
                                                              AppLocalizations.of(
                                                                context,
                                                              )!.priceWithCurrency(
                                                                val.price
                                                                    .toFormattedPrice(),
                                                              ) +
                                                              ')'
                                                        : '(' +
                                                              AppLocalizations.of(
                                                                context,
                                                              )!.priceWithCurrency(
                                                                val.price
                                                                    .toFormattedPrice(),
                                                              ) +
                                                              ')',
                                                    style:
                                                        AppTextStyles.textLink(
                                                          context,
                                                        ).copyWith(
                                                          color:
                                                              AppColors.onSurface(
                                                                context,
                                                              ),
                                                          fontSize: 14,
                                                          fontWeight:
                                                              FontWeight.w500,
                                                        ),
                                                  ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                }),
                                  ],
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                              ProductExtrasSection(
                                selectedQuantities: _selectedExtras,
                                cartQuantities: cartQuantities,
                                enabled: !_isSubmittingMainItem,
                                onQuantityChanged: (item, nextQty) {
                                  setState(() {
                                    if (nextQty <= 0) {
                                      _selectedExtras.remove(item.id);
                                      _selectedExtraItems.remove(item.id);
                                    } else {
                                      _selectedExtras[item.id] = nextQty;
                                      _selectedExtraItems[item.id] = item;
                                    }
                                  });
                                },
                              ),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ),
                      _ProductBottomBar(
                        quantity: _quantity,
                        total: total,
                        isSubmitting: _isSubmittingMainItem,
                        isStoreOpen: storeOpen,
                        isAvailable: effectiveAvailable,
                        storeAvailability: storeAvail,
                        isIncrementEnabled: storeOpen &&
                            effectiveAvailable &&
                            (maxQuantity == null || _quantity < maxQuantity),
                        onIncrement: () {
                          if (storeOpen &&
                              effectiveAvailable &&
                              (maxQuantity == null || _quantity < maxQuantity)) {
                            setState(() => _quantity++);
                          }
                        },
                        onDecrement: () {
                          if (!storeOpen || !effectiveAvailable) return;
                          if (_quantity > 1) {
                            setState(() => _quantity--);
                          }
                        },
                        onSubmit: () {
                          final authState = context.read<AuthBloc>().state;
                          if (authState is AuthGuest) {
                            showGuestGate(context);
                            return;
                          }
                          if (_isSubmittingMainItem) return;

                          final isBusy = storeAvail.toLowerCase() == 'busy';
                          if (!storeOpen && !isBusy) {
                            showTopSnackBar(
                              context,
                              l10n.storeClosedNow,
                              isError: true,
                            );
                            return;
                          }

                          if (!effectiveAvailable) {
                            showTopSnackBar(
                              context,
                              l10n.productUnavailable,
                              isError: true,
                            );
                            return;
                          }

                          if (maxQuantity != null && _quantity > maxQuantity) {
                            showTopSnackBar(
                              context,
                              l10n.maxQuantityReached(maxQuantity),
                              isError: true,
                            );
                            return;
                          }

                          final List<int> modifierIdsList = [];
                          _selectedOptions.forEach((modId, selectedIds) {
                            for (final optId in selectedIds) {
                              final idInt = int.tryParse(optId);
                              if (idInt != null) {
                                modifierIdsList.add(idInt);
                              }
                            }
                          });

                          _pendingExtrasToAdd
                            ..clear()
                            ..addAll(
                              _selectedExtras.entries.where((e) => e.value > 0),
                            );
                          _inFlightExtraProductId = null;
                          _awaitingClearBeforeAdd = false;
                          setState(() => _isSubmittingMainItem = true);
                          context.read<CartCubit>().addItem(
                            productId: product.id.toString(),
                            quantity: _quantity,
                            optionValueIds: modifierIdsList,
                            note: _notes.trim().isNotEmpty ? _notes.trim() : null,
                            isPickupIntent: widget.isPickupIntent,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    if (_cartExtrasCubit != null) {
      return BlocProvider<CartExtrasCubit>.value(
        value: _cartExtrasCubit!,
        child: content,
      );
    }

    return content;
  }

  Future<void> _showNotesDialog() async {
    final notes = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.overlay(context),
      useSafeArea: true,
      builder: (context) {
        return ProductNotesBottomSheet(
          initialNotes: _notes,
        );
      },
    );

    if (!mounted || notes == null) return;

    setState(() => _notes = notes);
  }
}

class _ProductHeader extends StatelessWidget {
  const _ProductHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => context.pop(),
          child: SizedBox(
            width: 28,
            height: 28,
            child: Center(
              child: SvgPicture.asset(
                AppAssets.productCloseIcon,
                width: 18,
                height: 18,
                colorFilter: ColorFilter.mode(
                  Theme.of(context).brightness == Brightness.dark
                      ? AppColors.text
                      : AppColors.onSurface(context),
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          title,
          textAlign: TextAlign.start,
          style: AppTextStyles.heading4(context).copyWith(
            color: AppColors.onSurface(context),
            fontSize: 16,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
      ],
    );
  }
}

class _HeroProductImage extends StatelessWidget {
  const _HeroProductImage({required this.imageAsset});

  final String imageAsset;

  @override
  Widget build(BuildContext context) {
    final trimmed = imageAsset.trim();
    final isNetwork =
        trimmed.startsWith('http://') || trimmed.startsWith('https://');
    final isLocalAsset = trimmed.isNotEmpty && !isNetwork;

    return SizedBox(
      height: 160,
      width: double.infinity,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 1. Wavy red stripes background (Bottom layer / First child in Stack)
          Positioned.fill(
            child: Image.asset(
              AppAssets.productDetailsStripes,
              fit: BoxFit.contain,
              width: double.infinity,
            ),
          ),
          // 2. Main Product Image (Foreground)
          if (isNetwork)
            AppNetworkImage(
              trimmed,
              width: double.infinity,
              height: 160,
              fit: BoxFit.contain,
            )
          else if (isLocalAsset)
            Image.asset(
              trimmed,
              width: 233,
              height: 140,
              fit: BoxFit.contain,
            )
          else
            Image.asset(
              AppAssets.productBurgerCombo,
              width: 233,
              height: 140,
              fit: BoxFit.contain,
            ),
        ],
      ),
    );
  }
}

class _ProductIntro extends StatelessWidget {
  const _ProductIntro({
    required this.product,
    required this.notes,
    required this.onAddNotes,
  });

  final MenuItem product;
  final String notes;
  final VoidCallback onAddNotes;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final hasNotes = notes.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          product.name,
          textAlign: TextAlign.start,
          style: AppTextStyles.body(context).copyWith(
            color: AppColors.onSurface(context),
            fontSize: 14,
            fontWeight: FontWeight.w400,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          product.description,
          textAlign: TextAlign.start,
          style: AppTextStyles.caption(context).copyWith(
            color: AppColors.paragraph(context),
            fontSize: 12,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onAddNotes,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SvgPicture.asset(AppAssets.cartEditIcon, width: 14, height: 14),
                const SizedBox(width: 4),
                Text(
                  hasNotes ? l10n.productEditNotes : l10n.productAddNotes,
                  style: AppTextStyles.textLink(context).copyWith(
                    color: AppColors.onSurface(context),
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (hasNotes) ...[
          const SizedBox(height: 16),
          _SavedProductNotes(notes: notes.trim()),
        ],
      ],
    );
  }
}

class _SavedProductNotes extends StatelessWidget {
  const _SavedProductNotes({required this.notes});

  final String notes;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.productYourNotes,
          textAlign: TextAlign.start,
          style: AppTextStyles.heading4(context).copyWith(
            color: AppColors.onSurface(context),
            fontSize: 15,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          notes,
          textAlign: TextAlign.start,
          style: AppTextStyles.caption(context).copyWith(
            color: AppColors.onSurface(context),
            fontSize: 12,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}

class ProductNotesBottomSheet extends StatefulWidget {
  const ProductNotesBottomSheet({
    required this.initialNotes,
    super.key,
  });

  final String initialNotes;

  @override
  State<ProductNotesBottomSheet> createState() =>
      _ProductNotesBottomSheetState();
}

class _ProductNotesBottomSheetState
    extends State<ProductNotesBottomSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialNotes,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  OutlineInputBorder _fieldBorder(
      BuildContext context,
      Color color,
      ) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: color, width: 0.5),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Material(
        color: AppColors.scaffoldBackground(context),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(20),
        ),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          child: _ProductNotesDialogContent(
            controller: _controller,
            l10n: l10n,
            fieldBorder: _fieldBorder,
          ),
        ),
      ),
    );
  }
}
class _ProductNotesDialogContent extends StatelessWidget {
  const _ProductNotesDialogContent({
    required this.controller,
    required this.l10n,
    required this.fieldBorder,
  });

  final TextEditingController controller;
  final AppLocalizations l10n;
  final OutlineInputBorder Function(BuildContext context, Color color)
  fieldBorder;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const ClampingScrollPhysics(),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.productNotesTitle,
              textAlign: TextAlign.center,
              style: AppTextStyles.appBarTitle(context).copyWith(
                color: AppColors.onSurface(context),
                fontSize: 16,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Divider(
              height: 1,
              thickness: 0.5,
              color: AppColors.border(context),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.productNotesTitle,
              textAlign: TextAlign.start,
              style: AppTextStyles.body(context).copyWith(
                color: AppColors.onSurface(context),
                fontSize: 14,
                fontWeight: FontWeight.w400,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 96,
              child: TextField(
                controller: controller,
                minLines: null,
                maxLines: null,
                expands: true,
                textAlign: TextAlign.start,
                textAlignVertical: TextAlignVertical.top,
                keyboardType: TextInputType.multiline,
                textInputAction: TextInputAction.newline,
                cursorColor: AppColors.cursor(context),
                style: AppTextStyles.inputText(
                  context,
                ).copyWith(fontSize: 12, height: 1.3),
                decoration: InputDecoration(
                  hintText: l10n.productNotesHint,
                  hintStyle: AppTextStyles.inputHint(context).copyWith(
                    color: AppColors.hint(context),
                    fontSize: 12,
                    height: 1.3,
                  ),
                  filled: true,
                  fillColor: AppColors.surfaceCard(context),
                  contentPadding: const EdgeInsetsDirectional.fromSTEB(
                    16,
                    16,
                    16,
                    16,
                  ),
                  border: fieldBorder(context, AppColors.border(context)),
                  enabledBorder: fieldBorder(
                    context,
                    AppColors.border(context),
                  ),
                  focusedBorder: fieldBorder(
                    context,
                    AppColors.fieldFocusBorder(context),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                FocusManager.instance.primaryFocus?.unfocus();
                Navigator.of(context).pop(controller.text.trim());
              },
              child: Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  l10n.productNotesSubmit,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.primaryButtonLabel.copyWith(
                    color: AppColors.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    height: 1.25,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductBottomBar extends StatelessWidget {
  const _ProductBottomBar({
    required this.quantity,
    required this.total,
    required this.onIncrement,
    required this.onDecrement,
    required this.onSubmit,
    this.isSubmitting = false,
    this.isIncrementEnabled = true,
    this.isStoreOpen = true,
    this.isAvailable = true,
    this.storeAvailability,
  });

  final int quantity;
  final double total;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onSubmit;
  final bool isSubmitting;
  final bool isIncrementEnabled;
  final bool isStoreOpen;
  final bool isAvailable;
  final String? storeAvailability;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isBusy = storeAvailability?.toLowerCase() == 'busy';
    final enabled = quantity > 0 && (isStoreOpen || isBusy) && isAvailable;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isButtonActive = enabled && !isSubmitting;

    final labelText = isBusy
        ? (Localizations.localeOf(context).languageCode == 'ar' ? 'المتجر مشغول حالياً' : 'Store is busy now')
        : (!isStoreOpen
            ? l10n.storeClosedNow
            : (!isAvailable ? l10n.productUnavailable : l10n.productAddToCart));

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceCard(context),
        border: Border(
          top: BorderSide(color: AppColors.border(context), width: 0.5),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 20, 16, 20),
          child: Row(
            children: [
              _BottomQuantityControl(
                quantity: quantity,
                onIncrement: onIncrement,
                onDecrement: onDecrement,
                isEnabled: isStoreOpen && isAvailable,  isIncrementEnabled: isIncrementEnabled,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: isButtonActive ? onSubmit : null,
                  child: Container(
                    height: 48,
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      16,
                      0,
                      16,
                      0,
                    ),
                    decoration: BoxDecoration(
                      color: isButtonActive
                          ? AppColors.primary
                          : AppColors.disabledButtonBackground(context),
                      borderRadius: BorderRadius.circular(10),
                      border: (!isButtonActive && isDark)
                          ? Border.all(
                              color: AppColors.border(context),
                              width: 0.5,
                            )
                          : null,
                    ),
                    child: isSubmitting
                        ? const Center(
                            child: SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            ),
                          )
                        : Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  labelText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      AppTextStyles.buttonHeading(
                                        context,
                                      ).copyWith(
                                        color: isButtonActive
                                            ? AppColors.text
                                            : AppColors.paragraph(context),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        height: 1.25,
                                      ),
                                ),
                              ),
                              Text(
                                l10n.cartPrice((total).toFormattedPrice()),
                                style: AppTextStyles.buttonHeading(context)
                                    .copyWith(
                                      color: isButtonActive
                                          ? AppColors.text
                                          : AppColors.paragraph(context),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      height: 1.25,
                                    ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomQuantityControl extends StatelessWidget {
  const _BottomQuantityControl({
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
    this.isIncrementEnabled = true,
    this.isEnabled = true, // 👈 جديد
  });

  final int quantity;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final bool isIncrementEnabled;
  final bool isEnabled; // 👈 جديد

  @override
  Widget build(BuildContext context) {
    final canIncrement = isEnabled && isIncrementEnabled;
    final canDecrement = isEnabled;

    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.surfaceCard(context),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border(context), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: canIncrement ? onIncrement : null,
            child: Container(
              width: 36,
              height: 48,
              alignment: Alignment.center,
              child: Opacity(
                opacity: canIncrement ? 1.0 : 0.3,
                child: SvgPicture.asset(
                  AppAssets.cartPlusIcon,
                  width: 20,
                  height: 20,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Opacity(
              opacity: isEnabled ? 1.0 : 0.5,
              child: Text(
               '$quantity',
                textAlign: TextAlign.center,
                style: AppTextStyles.body(context).copyWith(
                  color: AppColors.onSurface(context),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.35,
                ),
              ),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: canDecrement ? onDecrement : null,
            child: Container(
              width: 36,
              height: 48,
              alignment: Alignment.center,
              child: Opacity(
                opacity: canDecrement ? 1.0 : 0.3,
                child: SvgPicture.asset(
                  quantity <= 1
                      ? AppAssets.cartDeleteIcon
                      : AppAssets.cartMinusIcon,
                  width: 20,
                  height: 20,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatModifierTitle(BuildContext context, String rawName) {
  final l10n = AppLocalizations.of(context)!;
  final trimmed = rawName.trim();
  final lower = trimmed.toLowerCase();
  if (lower == 'إضافات' ||
      lower == 'اضافات' ||
      lower == 'الإضافات' ||
      lower == 'الاضافات' ||
      lower == 'extras' ||
      lower == 'extra' ||
      lower == 'addons' ||
      lower == 'addon' ||
      lower == 'add-ons' ||
      lower == 'add-on') {
    return l10n.productExtras;
  }
  if (lower == 'الحجم' ||
      lower == 'حجم' ||
      lower == 'الأحجام' ||
      lower == 'احجام' ||
      lower == 'size' ||
      lower == 'sizes') {
    return l10n.productSizes;
  }
  return rawName;
}

class _CustomAddonCheckbox extends StatelessWidget {
  const _CustomAddonCheckbox({
    required this.isSelected,
    required this.onTap,
  });

  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 24,
        height: 24,
        child: Center(
          child: isSelected
              ? Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.check_rounded,
                      size: 15,
                      color: Colors.white,
                    ),
                  ),
                )
              : Image.asset(
                  AppAssets.productCheckboxUnselected,
                  width: 20,
                  height: 20,
                  color: isDark ? const Color(0xFF383838) : null,
                ),
        ),
      ),
    );
  }
}
