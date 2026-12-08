import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/market.dart';
import '../entities/market_category.dart';
// LEGACY (C15): import '../entities/market_offer.dart';
// LEGACY (C15): import '../entities/market_sub_category.dart';
// LEGACY (C15): import '../entities/page_response_market.dart';
// LEGACY (C15): import '../entities/product.dart';

abstract class MarketRepository {
  Future<Either<Failure, Market>> getMarketDetail(String id);

  Future<Either<Failure, List<MarketCategory>>> getMarketCategories(
    String marketId,
  );

  Future<Either<Failure, List<Market>>> getFavoriteMarkets();

  /// Toggles favorite state. Returns the updated boolean `isFavorite`.
  Future<Either<Failure, bool>> toggleFavoriteMarket(String marketId);
}

// ── LEGACY (C15): unused members removed from `abstract class MarketRepository` ──
// Original code from HEAD, commented out. Uncomment inside the class to restore.
//   Future<Either<Failure, PageResponseMarket>> getMarkets({
//     String? search,
//     bool? pickupAvailable,
//     bool? isAvailable,
//     int page = 0,
//     int size = 20,
//   });
//
//   Future<Either<Failure, List<MarketSubCategory>>> getMarketSubCategories({
//     required String marketId,
//     required String categoryId,
//   });
//
//   Future<Either<Failure, List<Product>>> getMarketProducts({
//     required String marketId,
//     required String categoryId,
//     required String subCategoryId,
//   });
//
//   Future<Either<Failure, List<MarketOffer>>> getMarketOffers(String marketId);
//
