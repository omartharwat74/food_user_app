// LEGACY (C15): unused (no route/caller/DI) — removed from build, kept for reference.
// Original content from HEAD, fully commented out. Uncomment to restore.

// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:food_user_app/features/restaurant/domain/entities/menu_item.dart';
// import 'package:food_user_app/features/restaurant/domain/entities/restaurant.dart';
// import 'package:food_user_app/features/restaurant/domain/repositories/menu_repository.dart';
// import 'package:food_user_app/features/restaurant/domain/repositories/restaurant_repository.dart';
// import 'package:food_user_app/core/utils/store_address_cache.dart';
// import 'store_detail_state.dart';
//
// class StoreDetailCubit extends Cubit<StoreDetailState> {
//   static Restaurant? lastLoadedStore;
//
//   final RestaurantRepository _restaurantRepository;
//   final MenuRepository _menuRepository;
//
//   StoreDetailCubit({
//     required RestaurantRepository restaurantRepository,
//     required MenuRepository menuRepository,
//   }) : _restaurantRepository = restaurantRepository,
//        _menuRepository = menuRepository,
//        super(const StoreDetailState.initial());
//
//   Future<void> loadStoreDetails(String storeId) async {
//     emit(const StoreDetailState.loading());
//     try {
//       final restaurantResult = await _restaurantRepository.getRestaurantDetail(
//         storeId,
//       );
//       if (isClosed) return;
//       final menuResult = await _menuRepository.getRestaurantMenu(storeId);
//       if (isClosed) return;
//
//       restaurantResult.fold(
//         (failure) => emit(StoreDetailState.error(failure.message)),
//         (restaurant) {
//           lastLoadedStore = restaurant;
//           StoreAddressCache.set(restaurant.id, restaurant.address);
//           StoreAddressCache.set(storeId, restaurant.address);
//           menuResult.fold(
//             (failure) => emit(StoreDetailState.error(failure.message)),
//             (categories) {
//               final List<MenuItem> featuredProducts = categories
//                   .expand((cat) => cat.items)
//                   .take(10)
//                   .toList();
//
//               emit(
//                 StoreDetailState.loaded(
//                   store: restaurant,
//                   categories: categories,
//                   featuredProducts: featuredProducts,
//                 ),
//               );
//             },
//           );
//         },
//       );
//     } catch (e) {
//       if (isClosed) return;
//       emit(StoreDetailState.error(e.toString()));
//     }
//   }
// }
//