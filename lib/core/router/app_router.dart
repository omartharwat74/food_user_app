import 'package:go_router/go_router.dart';
import 'package:food_user_app/features/profile/presentation/pages/verify_phone_otp_args.dart';

import 'package:food_user_app/features/auth/presentation/pages/complete_profile_args.dart';

import 'route_names.dart';
import 'auth_session.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/splash/presentation/pages/splash_screen.dart';
import '../../features/onboarding/presentation/pages/onboarding_screen.dart';
import '../../features/auth/presentation/pages/auth_entry_screen.dart';
import '../../features/auth/presentation/pages/phone_auth_screen.dart';
import '../../features/auth/presentation/pages/mock_otp_screen.dart';
import '../../features/auth/presentation/pages/complete_profile_screen.dart';
import '../../features/auth/presentation/pages/terms_and_conditions_screen.dart';
import '../../features/main/presentation/pages/main_layout.dart';
import '../../features/home/presentation/pages/search_screen.dart';
import '../../features/home/presentation/pages/search_results_screen.dart';
import '../../features/home/presentation/pages/spotlight_stores_screen.dart';
import '../../features/notifications/presentation/pages/notifications_screen.dart';
import '../../features/restaurant/presentation/models/restaurant_detail_args.dart';
import '../../features/restaurant/presentation/pages/restaurant_detail_screen.dart';

import '../../features/restaurant/presentation/pages/restaurant_search_screen.dart';
import '../../features/restaurant/presentation/cubit/product_detail_cubit.dart';
import '../../features/restaurant/domain/entities/menu_item.dart';
import '../../features/cart/presentation/pages/cart_screen.dart';
import '../../features/product/presentation/pages/product_details_screen.dart';
import '../../features/checkout/presentation/pages/checkout_screen.dart';
import '../../features/checkout/domain/entities/map_picker_result.dart';
import '../../features/checkout/presentation/pages/address_selection_screen.dart';
import '../../features/checkout/presentation/pages/map_picker_screen.dart';
import '../../features/checkout/presentation/pages/payment_method_screen.dart';
import '../../features/checkout/presentation/pages/order_confirmation_screen.dart';
import '../../features/order/domain/entities/order.dart';
import '../../features/order/presentation/pages/order_detail_screen.dart';
import '../../features/order/presentation/utils/order_status_mapper.dart';
import '../../features/order/presentation/pages/order_history_screen.dart';
import '../../features/order/presentation/pages/rate_order_screen.dart';
import '../../features/profile/presentation/pages/profile_screen.dart';
import '../../features/profile/presentation/pages/edit_profile_screen.dart';
import '../../features/profile/presentation/pages/change_phone_screen.dart';
import '../../features/profile/presentation/pages/verify_phone_otp_screen.dart';
import '../../features/profile/presentation/pages/address_book_screen.dart';
import '../../features/profile/presentation/pages/add_edit_address_screen.dart'
    as profile_address;
import '../../features/profile/presentation/pages/wallet_screen.dart';
import '../../features/profile/presentation/pages/favourites_screen.dart';

import '../../features/profile/presentation/pages/settings_screen.dart';
import '../../features/support/presentation/pages/help_support_screen.dart';
import '../../features/support/presentation/pages/about_screen.dart';
import '../../features/service_listing/presentation/models/service_listing_type.dart';
import '../../features/service_listing/presentation/pages/service_listing_screen.dart';
import '../../features/search/presentation/pages/unified_results_screen.dart';
import '../../features/search/presentation/models/results_config.dart';
import '../../features/market/presentation/pages/market_details_screen.dart';
import '../../features/market/presentation/pages/store_search_screen.dart';
import '../../features/store/presentation/cubit/store_search/store_search_cubit.dart';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:food_user_app/core/di/injection_container.dart';
import 'package:food_user_app/features/home/presentation/cubit/home_cubits.dart';

// LEGACY (C17 / L9): imports for the commented-out routes below.
// import '../../features/checkout/presentation/pages/add_edit_address_screen.dart';
// import '../../features/order/presentation/pages/order_tracking_screen.dart';
// LEGACY (C15): imports for the commented-out routes below.
// import '../../features/market/presentation/pages/markets_list_screen.dart';
// import '../../features/restaurant/presentation/pages/menu_item_detail_screen.dart';

class AppRouter {
  AppRouter._();

  static final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  /// Login state as seen by the router guard (L10).
  static final AuthSession authSession = sl.isRegistered<AuthBloc>()
      ? AuthSession(
          states: sl<AuthBloc>().stream,
          initialState: sl<AuthBloc>().state,
        )
      : AuthSession();

  static final router = GoRouter(
    initialLocation: RouteNames.splash,
    refreshListenable: authSession,
    redirect: (context, state) => authSession.redirect(state.uri),
    routes: [
      GoRoute(path: RouteNames.splash, builder: (c, s) => const SplashScreen()),
      GoRoute(
        path: RouteNames.onboarding,
        builder: (c, s) => const OnboardingScreen(),
      ),
      GoRoute(
        path: RouteNames.authEntry,
        builder: (c, s) {
          authSession.rememberReturnFromLoginUri(s.uri);
          return const AuthEntryScreen();
        },
      ),
      GoRoute(
        path: RouteNames.phoneAuth,
        builder: (c, s) {
          final args = s.extra is PhoneAuthArgs
              ? s.extra as PhoneAuthArgs
              : const PhoneAuthArgs();
          return PhoneAuthScreen(args: args);
        },
      ),
      GoRoute(
        path: RouteNames.mockOtp,
        builder: (c, s) {
          final args = s.extra is MockOtpArgs
              ? s.extra as MockOtpArgs
              : const MockOtpArgs(phoneNumber: '');
          return MockOtpScreen(args: args);
        },
      ),
      GoRoute(
        path: RouteNames.completeProfile,
        builder: (c, s) {
          if (s.extra is CompleteProfileArgs) {
            final args = s.extra as CompleteProfileArgs;
            return CompleteProfileScreen(
              registrationToken: args.registrationToken,
              requiredFields: args.requiredFields,
            );
          }
          final registrationToken = s.extra is String ? s.extra as String : '';
          return CompleteProfileScreen(
            registrationToken: registrationToken,
            requiredFields: const [],
          );
        },
      ),
      GoRoute(
        path: RouteNames.termsAndConditions,
        builder: (c, s) => const TermsAndConditionsScreen(),
      ),
      GoRoute(
        path: RouteNames.home,
        builder: (c, s) => MainLayout(key: MainLayout.globalKey),
      ),
      GoRoute(
        path: RouteNames.search,
        builder: (c, s) {
          final sectionIdStr = s.uri.queryParameters['sectionId'] ??
              s.uri.queryParameters['section_id'];
          final sectionId = int.tryParse(sectionIdStr ?? '') ??
              (s.extra is int ? s.extra as int : null);
          return SearchScreen(sectionId: sectionId);
        },
      ),
      GoRoute(
        path: RouteNames.searchResults,
        builder: (c, s) => const SearchResultsScreen(),
      ),
      GoRoute(
        path: RouteNames.serviceListing,
        builder: (c, s) {
          final sectionIdStr = s.uri.queryParameters['sectionId'];
          final sectionId = int.tryParse(sectionIdStr ?? '1') ?? 1;

          return MultiBlocProvider(
            providers: [
              BlocProvider<TagsCubit>(create: (_) => sl<TagsCubit>()),
              BlocProvider<StoresCubit>(create: (_) => sl<StoresCubit>()),
            ],
            child: ServiceListingScreen(
              type: ServiceListingType.fromPathSegment(
                s.pathParameters['type'],
              ),
              sectionId: sectionId,
            ),
          );
        },
      ),
      GoRoute(
        path: RouteNames.restaurantList,
        builder: (c, s) => MultiBlocProvider(
          providers: [
            BlocProvider<TagsCubit>(create: (_) => sl<TagsCubit>()),
            BlocProvider<StoresCubit>(create: (_) => sl<StoresCubit>()),
          ],
          child: const ServiceListingScreen(
            type: ServiceListingType.restaurants,
          ),
        ),
      ),
      GoRoute(
        path: RouteNames.restaurantDetail,
        builder: (c, s) {
          final isPickup = s.uri.queryParameters['is_pickup'] == 'true' ||
              (s.extra is RestaurantDetailArgs &&
                  (s.extra as RestaurantDetailArgs).isPickupIntent) ||
              (s.extra is Map && (s.extra as Map)['isPickupIntent'] == true);
          return RestaurantDetailScreen(
            restaurantId: s.pathParameters['id'] ?? 'az-al-sham',
            restaurant: s.extra is RestaurantDetailArgs
                ? s.extra as RestaurantDetailArgs
                : null,
            isPickupIntent: isPickup,
          );
        },
      ),

      GoRoute(
        path: RouteNames.restaurantSearch,
        builder: (c, s) => RestaurantSearchScreen(
          restaurantId: s.pathParameters['id'] ?? 'az-al-sham',
        ),
      ),
      // LEGACY (C15): no navigation reaches `/markets` — kept commented.
      // GoRoute(
      //   path: RouteNames.marketsList,
      //   builder: (c, s) => const MarketsListScreen(),
      // ),
      GoRoute(
        path: RouteNames.marketDetail,
        builder: (c, s) =>
            MarketDetailsScreen(marketId: s.pathParameters['id'] ?? ''),
      ),
      // Alias route: /market-details/:id — resolves to the same screen.
      // Fixes "route could not be found" when navigation uses this path variant.
      GoRoute(
        path: RouteNames.marketDetails,
        builder: (c, s) =>
            MarketDetailsScreen(marketId: s.pathParameters['id'] ?? ''),
      ),

      // Store Search — dedicated screen for searching inside a hypermarket.
      // Uses GET /api/v1/stores/products/search (NOT /all which is blocked for major stores).
      GoRoute(
        path: RouteNames.storeSearch,
        builder: (c, s) {
          final storeId = s.pathParameters['id'] ?? '';
          return BlocProvider<StoreSearchCubit>(
            create: (_) => sl<StoreSearchCubit>(),
            child: StoreSearchScreen(storeId: storeId),
          );
        },
      ),

      GoRoute(
        path: RouteNames.unifiedResults,
        builder: (c, s) {
          final config = s.extra is ResultsConfig
              ? s.extra as ResultsConfig
              : const ResultsConfig();
          return UnifiedResultsScreen(config: config);
        },
      ),
      // LEGACY (C15): no navigation reaches `/menu-item/:id` — kept commented.
      // GoRoute(
      //   path: RouteNames.menuItemDetail,
      //   builder: (c, s) {
      //     final item = s.extra as MenuItem;
      //     return BlocProvider<ProductDetailCubit>(
      //       create: (_) =>
      //           sl<ProductDetailCubit>()..fetchProductDetails(item.id),
      //       child: MenuItemDetailScreen(item: item),
      //     );
      //   },
      // ),
      GoRoute(path: RouteNames.cart, builder: (c, s) => const CartScreen()),
      GoRoute(
        path: RouteNames.productDetails,
        builder: (c, s) {
          String? storeId = s.uri.queryParameters['store_id'];
          final isPickup = s.uri.queryParameters['is_pickup'] == 'true' ||
              (s.extra is Map && (s.extra as Map)['isPickupIntent'] == true);
          MenuItem item;
          if (s.extra is MenuItem) {
            item = s.extra as MenuItem;
            storeId ??= item.storeId;
          } else if (s.extra is Map<String, dynamic>) {
            final map = s.extra as Map<String, dynamic>;
            item = map['item'] as MenuItem;
            storeId ??= map['store_id']?.toString() ?? item.storeId;
          } else {
            item = const MenuItem(
              id: 'burger-combo',
              name: 'Burger meal with fries offer',
              description:
                  'Fresh burger sandwich with grilled beef and special sauce, served with fries.',
              price: 200,
              originalPrice: 200,
              imageUrl: '',
              available: true,
            );
          }
          return Scaffold(
            backgroundColor: Colors.black54,
            body: SafeArea(
              bottom: false,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => c.pop(),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: GestureDetector(
                    onTap: () {},
                    child: BlocProvider<ProductDetailCubit>(
                      create: (context) =>
                          sl<ProductDetailCubit>()..fetchProductDetails(item.id),
                      child: ProductDetailsScreen(
                        item: item,
                        storeId: storeId,
                        isPickupIntent: isPickup,
                        isStoreOpen: item.isStoreOpen,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: RouteNames.checkout,
        builder: (c, s) {
          String? couponCode;
          String? note;
          bool isSelfPickup = false;
          String? restaurantName;
          String? restaurantAddress;
          String? storeId;
          if (s.extra is String) {
            couponCode = s.extra as String;
          } else if (s.extra is Map) {
            final map = s.extra as Map;
            couponCode = map['couponCode'] as String?;
            note = map['note'] as String?;
            isSelfPickup = map['isSelfPickup'] as bool? ?? false;
            restaurantName = map['restaurantName'] as String?;
            restaurantAddress = map['restaurantAddress'] as String?;
            storeId = map['storeId']?.toString();
          }
          return CheckoutScreen(
            couponCode: couponCode,
            initialNote: note,
            isSelfPickup: isSelfPickup,
            restaurantName: restaurantName,
            restaurantAddress: restaurantAddress,
            storeId: storeId,
          );
        },
      ),
      GoRoute(
        path: RouteNames.addressSelection,
        builder: (c, s) => const AddressSelectionScreen(),
      ),
      // LEGACY (C17): old checkout address editor — replaced by the profile
      // address book flow. Kept commented for reference.
      // GoRoute(
      //   path: RouteNames.addEditAddress,
      //   builder: (c, s) {
      //     final result = s.extra is MapPickerResult
      //         ? s.extra as MapPickerResult
      //         : null;
      //     return AddEditAddressScreen(mapResult: result);
      //   },
      // ),
      GoRoute(
        path: RouteNames.mapPicker,
        builder: (c, s) {
          final args = s.extra is MapPickerArgs
              ? s.extra as MapPickerArgs
              : const MapPickerArgs();
          return MapPickerScreen.fromArgs(args);
        },
      ),
      GoRoute(
        path: RouteNames.paymentMethod,
        builder: (c, s) => const PaymentMethodScreen(),
      ),
      GoRoute(
        path: RouteNames.orderConfirmation,
        builder: (c, s) {
          final orderId = s.pathParameters['id'] ?? '';
          return OrderConfirmationScreen(orderId: orderId);
        },
      ),
      // LEGACY (L9/B5c): tracking screen removed — confirmation opens order
      // details instead. Kept commented for reference.
      // GoRoute(
      //   path: RouteNames.orderTracking,
      //   builder: (c, s) {
      //     final orderId = s.pathParameters['id'] ?? '';
      //     return OrderTrackingScreen(orderId: orderId);
      //   },
      // ),
      GoRoute(
        path: RouteNames.orderDetail,
        pageBuilder: (c, s) {
          final orderId = s.pathParameters['id'] ?? '';
          final extra = s.extra;
          Order? initialOrder;
          OrderDetailsStatus status = OrderDetailsStatus.waitingAcceptance;
          if (extra is Order) {
            initialOrder = extra;
            status = toOrderDetailsStatus(normalizeOrderStatus(extra.status));
          } else if (extra is OrderDetailsStatus) {
            status = extra;
          }
          return CupertinoPage<Order?>(
            key: s.pageKey,
            child: OrderDetailsScreen(
              orderId: orderId,
              initialOrder: initialOrder,
              status: status,
            ),
          );
        },
      ),
      GoRoute(
        path: RouteNames.orderHistory,
        builder: (c, s) => const OrderHistoryScreen(),
      ),
      GoRoute(
        path: RouteNames.rateOrder,
        builder: (c, s) => const RateOrderScreen(),
      ),
      GoRoute(
        path: RouteNames.profile,
        builder: (c, s) => const ProfileScreen(),
      ),
      GoRoute(
        path: RouteNames.editProfile,
        builder: (c, s) => const EditProfileScreen(),
      ),
      GoRoute(
        path: RouteNames.changePhone,
        builder: (c, s) => const ChangePhoneScreen(),
      ),
      GoRoute(
        path: RouteNames.verifyPhoneOtp,
        builder: (c, s) {
          if (s.extra is VerifyPhoneOtpArgs) {
            return VerifyPhoneOtpScreen(args: s.extra as VerifyPhoneOtpArgs);
          }
          final phone = s.extra is String ? s.extra as String : '';
          return VerifyPhoneOtpScreen(
            args: VerifyPhoneOtpArgs(phoneNumber: phone),
          );
        },
      ),
      GoRoute(
        path: RouteNames.addressBook,
        builder: (c, s) => const AddressBookScreen(),
      ),
      GoRoute(
        path: RouteNames.addressBookAddMap,
        builder: (c, s) {
          final isOnboarding = s.uri.queryParameters['isOnboarding'] == 'true';
          return MapPickerScreen(
            mode: isOnboarding ? MapPickerMode.onboarding : MapPickerMode.add,
          );
        },
      ),
      GoRoute(
        path: RouteNames.addressBookAddDetails,
        builder: (c, s) {
          final args = s.extra is profile_address.ProfileAddressDetailsArgs
              ? s.extra as profile_address.ProfileAddressDetailsArgs
              : null;
          final result =
              args?.mapResult ??
              (s.extra is MapPickerResult ? s.extra as MapPickerResult : null);

          final isOnboardingQuery =
              s.uri.queryParameters['isOnboarding'] == 'true';
          final isOnboarding = args?.isOnboarding == true || isOnboardingQuery;

          return profile_address.AddressDetailsScreen(
            mode: isOnboarding
                ? profile_address.AddressFlowMode.onboarding
                : profile_address.AddressFlowMode.add,
            mapResult: result,
          );
        },
      ),
      GoRoute(
        path: RouteNames.addressBookEditMap,
        builder: (c, s) {
          final args = s.extra is MapPickerArgs
              ? s.extra as MapPickerArgs
              : const MapPickerArgs(mode: MapPickerMode.edit);
          return MapPickerScreen.fromArgs(args);
        },
      ),
      GoRoute(
        path: RouteNames.addressBookEditDetails,
        builder: (c, s) {
          final args = s.extra is profile_address.ProfileAddressDetailsArgs
              ? s.extra as profile_address.ProfileAddressDetailsArgs
              : null;
          final result =
              args?.mapResult ??
              (s.extra is MapPickerResult ? s.extra as MapPickerResult : null);
          return profile_address.AddressDetailsScreen(
            mode: profile_address.AddressFlowMode.edit,
            addressId: args?.addressId,
            mapResult: result,
          );
        },
      ),
      GoRoute(
        path: RouteNames.favourites,
        builder: (c, s) => const FavouritesScreen(),
      ),
      GoRoute(
        path: RouteNames.wallet,
        builder: (c, s) => const WalletScreen(),
      ),

      GoRoute(
        path: RouteNames.settings,
        builder: (c, s) => const SettingsScreen(),
      ),
      GoRoute(
        path: RouteNames.helpSupport,
        builder: (c, s) {
          int? orderId;
          final extra = s.extra;
          if (extra is int) {
            orderId = extra;
          } else if (extra is String) {
            orderId = int.tryParse(extra);
          } else if (extra is Map) {
            final raw = extra['order_id'] ?? extra['orderId'];
            if (raw is int) {
              orderId = raw;
            } else if (raw is String) {
              orderId = int.tryParse(raw);
            }
          }
          return HelpSupportScreen(orderId: orderId);
        },
      ),
      GoRoute(path: RouteNames.about, builder: (c, s) => const AboutScreen()),
      GoRoute(
        path: RouteNames.spotlightStores,
        builder: (c, s) => SpotlightStoresScreen(
          spotlightId: int.tryParse(s.pathParameters['id'] ?? '') ?? 0,
          title: s.uri.queryParameters['name'] ?? '',
        ),
      ),
      GoRoute(
        path: RouteNames.notifications,
        builder: (c, s) => const NotificationsScreen(),
      ),
    ],
  );
}
