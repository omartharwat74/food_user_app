import 'package:flutter/material.dart';
import 'package:food_user_app/core/widgets/delivery_time_text.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:food_user_app/core/router/route_names.dart';
import 'package:food_user_app/core/theme/app_colors.dart';
import 'package:food_user_app/core/theme/app_radius.dart';
import 'package:food_user_app/core/theme/text_styles.dart';
import 'package:food_user_app/core/utils/price_extension.dart';
import 'package:food_user_app/l10n/app_localizations.dart';
import 'package:food_user_app/features/restaurant/domain/entities/restaurant.dart';
import 'package:food_user_app/features/restaurant/presentation/cubit/favorite_cubit.dart';
import 'package:food_user_app/features/restaurant/presentation/cubit/favorite_state.dart';
import 'package:food_user_app/features/restaurant/presentation/models/restaurant_detail_args.dart';
import 'package:food_user_app/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:food_user_app/features/auth/presentation/bloc/auth_state.dart';
import 'package:food_user_app/core/widgets/guest_gate_bottom_sheet.dart';

class RestaurantCard extends StatelessWidget {
  final Restaurant restaurant;
  final double width;

  const RestaurantCard({required this.restaurant, this.width = 223, super.key});

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Material(
      color: AppColors.surfaceCard(context),
      borderRadius: const BorderRadius.all(AppRadius.md),
      child: InkWell(
        borderRadius: const BorderRadius.all(AppRadius.md),
        onTap: () {
          debugPrint(
            '🛠️ Tapped Store: ${restaurant.name} | isMajor: ${restaurant.isMajor}',
          );
          if (restaurant.isMajor == true) {
            context.push(RouteNames.marketDetailsFor(restaurant.id));
          } else {
            context.push(
              RouteNames.restaurantDetailFor(restaurant.id),
              extra: RestaurantDetailArgs(
                id: restaurant.id,
                name: restaurant.name,
                description: restaurant.cuisineType,
                deliveryTime:
                    '${restaurant.deliveryTimeMin}-${restaurant.deliveryTimeMax} min',
                rating: restaurant.rating,
                logoAsset: restaurant.logoUrl,
                coverAsset: restaurant.coverImageUrl,
                initialFavorite: restaurant.isFavorited,
              ),
            );
          }
        },
        child: Container(
          width: width,
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(Radius.circular(12)),
            border: Border.all(color: AppColors.border(context), width: 0.5),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 116,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(12),
                        ),
                        child: (restaurant.coverImageUrl.isNotEmpty)
                            ? Image.network(
                                restaurant.coverImageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    (restaurant.logoUrl.isNotEmpty)
                                    ? Image.network(
                                        restaurant.logoUrl,
                                        fit: BoxFit.cover,
                                      )
                                    : const ColoredBox(color: Colors.grey),
                              )
                            : (restaurant.logoUrl.isNotEmpty)
                            ? Image.network(
                                restaurant.logoUrl,
                                fit: BoxFit.cover,
                              )
                            : const ColoredBox(color: Colors.grey),
                      ),
                    ),
                    Positioned(
                      left: isArabic ? 10 : null,
                      right: isArabic ? null : 10,
                      top: 10,
                      child: BlocBuilder<FavoriteCubit, FavoriteState>(
                        builder: (context, state) {
                          final favoriteIds = state.maybeWhen(
                            loaded: (ids, restaurants) => ids,
                            error: (ids, restaurants, message) => ids,
                            orElse: () => restaurant.isFavorited
                                ? {restaurant.id}
                                : <String>{},
                          );
                          final isFav = favoriteIds.contains(restaurant.id);

                          return GestureDetector(
                            onTap: () {
                              final authState = context.read<AuthBloc>().state;
                              if (authState is AuthGuest) {
                                showGuestGate(context);
                                return;
                              }
                              context.read<FavoriteCubit>().toggleFavorite(
                                restaurant.id,
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isFav
                                        ? AppLocalizations.of(
                                            context,
                                          )!.itemRemovedFromFavorites
                                        : AppLocalizations.of(
                                            context,
                                          )!.itemAddedToFavorites,
                                  ),
                                ),
                              );
                            },
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: AppColors.surfaceCard(context),
                                borderRadius: const BorderRadius.all(
                                  AppRadius.full,
                                ),
                              ),
                              child: Center(
                                child: Icon(
                                  isFav
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  size: 14,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  restaurant.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.start,
                                  style: AppTextStyles.body(context).copyWith(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              _AvailabilityBadge(
                                availability: restaurant.availability,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _RatingBadge(
                          rating: (restaurant.rating).toStringAsFixed(1),
                        ),
                      ],
                    ),
                    if (restaurant.tags.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              restaurant.tags.join(' ، '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.start,
                              style: AppTextStyles.caption(
                                context,
                              ).copyWith(fontSize: 12.5, height: 1.25),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          color: AppColors.metaIcon,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        DeliveryTimeText(
                          minTime: restaurant.deliveryTimeMin,
                          maxTime: restaurant.deliveryTimeMax,
                          style: AppTextStyles.caption(context).copyWith(
                            fontSize: 12,
                            height: 1.25,
                            color: AppColors.onSurface(context),
                          ),
                        ),
                        if ((restaurant.minOrderAmount ?? 0) > 0) ...[
                          const SizedBox(width: 8),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: Text(
                                '${AppLocalizations.of(context)!.restaurantRateMinimumOrder}: '
                                '${AppLocalizations.of(context)!.cartPrice(
                                  (restaurant.minOrderAmount ?? 0)
                                      .toFormattedPrice(),
                                )}',
                                maxLines: 1,
                                style: AppTextStyles.caption(context).copyWith(
                                  fontSize: 11,
                                  height: 1.25,
                                  color: AppColors.onSurface(context),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RatingBadge extends StatelessWidget {
  const _RatingBadge({required this.rating});

  final String rating;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    const icon = Icon(
      Icons.star_rounded,
      color: AppColors.ratingStar,
      size: 14,
    );
    final text = Text(
      rating,
      style: AppTextStyles.body(context).copyWith(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        height: 1.1,
      ),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2.5),
      decoration: BoxDecoration(
        color: AppColors.scaffoldBackground(context),
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: isRtl
            ? [icon, const SizedBox(width: 3), text]
            : [text, const SizedBox(width: 3), icon],
      ),
    );
  }
}

class _AvailabilityBadge extends StatelessWidget {
  const _AvailabilityBadge({required this.availability});
  final String availability;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    Color color;
    String text;
    switch (availability.toLowerCase()) {
      case 'busy':
        color = const Color(0xFFEFBE1C);
        text = l10n.statusBusy;
        break;
      case 'closed':
        color = const Color(0xFFEC2D30);
        text = l10n.statusClosed;
        break;
      case 'open':
      default:
        color = const Color(0xFF0C9D61);
        text = l10n.statusOpen;
        break;
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 3),
        Text(
          text,
          style: AppTextStyles.caption(
            context,
          ).copyWith(fontSize: 12, color: color, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
