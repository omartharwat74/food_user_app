import 'package:dartz/dartz.dart';
import 'package:food_user_app/core/errors/failures.dart';
import 'package:food_user_app/core/pagination/paged_list_cubit.dart';
import 'package:food_user_app/features/restaurant/domain/entities/review.dart';
// LEGACY (C15): import 'package:food_user_app/features/restaurant/domain/entities/branch.dart';
// LEGACY (C15): import 'package:food_user_app/features/restaurant/domain/entities/offer.dart';
// LEGACY (C15): import 'package:food_user_app/features/restaurant/domain/entities/page_response_restaurant.dart';
import 'package:food_user_app/features/restaurant/domain/entities/restaurant.dart';

abstract class RestaurantRepository {
  /// Fetches full store data from `/api/v1/stores/show?id={storeId}`.
  Future<Either<Failure, Restaurant>> getStoreDetails(String storeId);

  Future<Either<Failure, List<Restaurant>>> getFavorites();

  Future<Either<Failure, Unit>> toggleFavorite(String id);

  /// `GET /api/v1/reviews?store_id=` — paginated store reviews (C12).
  Future<Either<Failure, PageResult<Review>>> getStoreReviews(
    String storeId, {
    int page = 1,
    int perPage = 10,
  });
}

// ── LEGACY (C15): unused members removed from `abstract class RestaurantRepository` ──
// Original code from HEAD, commented out. Uncomment inside the class to restore.
//   Future<Either<Failure, PageResponseRestaurant>> getRestaurants({
//     int page = 0,
//     int size = 20,
//     String? categoryId,
//   });
//
//   Future<Either<Failure, Restaurant>> getRestaurantDetail(String id);
//
//   Future<Either<Failure, List<Branch>>> getBranches(String restaurantId);
//
//   Future<Either<Failure, List<Offer>>> getOffers(String restaurantId);
//
