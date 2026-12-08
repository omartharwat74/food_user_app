// LEGACY (C15): unused (no route/caller/DI) — removed from build, kept for reference.
// Original content from HEAD, fully commented out. Uncomment to restore.

// import 'package:freezed_annotation/freezed_annotation.dart';
// import 'package:food_user_app/features/restaurant/domain/entities/restaurant.dart';
//
// import 'package:food_user_app/core/utils/bool_converter.dart';
//
// part 'restaurant_list_state.freezed.dart';
//
// @freezed
// abstract class RestaurantListState with _$RestaurantListState {
//   const factory RestaurantListState.initial() = _Initial;
//   const factory RestaurantListState.loading() = _Loading;
//   const factory RestaurantListState.loaded({
//     @Default([]) List<Restaurant> restaurants,
//     @IntBoolConverter() @Default(false) bool hasMore,
//     @Default(0) int currentPage,
//   }) = _Loaded;
//   const factory RestaurantListState.error(String message) = _Error;
// }
//