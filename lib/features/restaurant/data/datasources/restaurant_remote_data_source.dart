import 'package:dio/dio.dart';
import 'package:food_user_app/core/constants/api_endpoints.dart';
import 'package:food_user_app/core/network/dio_error_mapper.dart';
import 'package:food_user_app/core/pagination/paged_list_cubit.dart';
import 'package:food_user_app/features/restaurant/data/models/review_dto.dart';
import 'package:food_user_app/features/restaurant/data/models/restaurant_dto.dart';
// LEGACY (C15): import 'package:food_user_app/features/restaurant/data/models/branch_dto.dart';
// LEGACY (C15): import 'package:food_user_app/features/restaurant/data/models/offer_dto.dart';
// LEGACY (C15): import 'package:food_user_app/features/restaurant/data/models/page_response_restaurant_dto.dart';

abstract class RestaurantRemoteDataSource {
  /// Fetches full store details from `GET /api/v1/stores/show?id={storeId}`.
  Future<RestaurantDto> getStoreDetails(String storeId);

  Future<List<RestaurantDto>> getFavorites();

  Future<void> toggleFavorite(String id);

  /// `GET /api/v1/reviews?store_id=&per_page=&page=` (C12)
  Future<PageResult<ReviewDto>> getStoreReviews(
    String storeId, {
    int page = 1,
    int perPage = 10,
  });
}

class RestaurantRemoteDataSourceImpl implements RestaurantRemoteDataSource {
  final Dio _dio;

  RestaurantRemoteDataSourceImpl({required Dio dio}) : _dio = dio;

  @override
  Future<RestaurantDto> getStoreDetails(String storeId) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.storeShow,
        queryParameters: {'id': storeId},
      );
      final raw = response.data;
      if (raw is! Map<String, dynamic> || !raw.containsKey('data')) {
        throw const FormatException('Expected store details envelope');
      }
      final dto = RestaurantDto.fromJson(raw['data'] as Map<String, dynamic>);
      return dto;
    } on DioException catch (e) {
      throw DioErrorMapper.map(e);
    }
  }

  @override
  Future<List<RestaurantDto>> getFavorites() async {
    try {
      final response = await _dio.get<dynamic>(ApiEndpoints.favoritesList);
      final raw = response.data;

      List<dynamic> items = [];
      if (raw is List) {
        items = raw;
      } else if (raw is Map<String, dynamic>) {
        if (raw['data'] is List) {
          items = raw['data'] as List<dynamic>;
        } else if (raw['data'] is Map<String, dynamic> &&
            raw['data']['items'] is List) {
          items = raw['data']['items'] as List<dynamic>;
        } else if (raw['items'] is List) {
          items = raw['items'] as List<dynamic>;
        }
      } else {
        throw const FormatException('Expected list of favorite restaurants');
      }

      return items
          .map((json) => RestaurantDto.fromJson(json as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw DioErrorMapper.map(e);
    }
  }

  @override
  Future<void> toggleFavorite(String id) async {
    try {
      await _dio.post<dynamic>(
        ApiEndpoints.favoritesToggle,
        data: {'store_id': int.tryParse(id) ?? id},
      );
    } on DioException catch (e) {
      throw DioErrorMapper.map(e);
    }
  }

  @override
  Future<PageResult<ReviewDto>> getStoreReviews(
    String storeId, {
    int page = 1,
    int perPage = 10,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        ApiEndpoints.reviews,
        queryParameters: {
          'store_id': int.tryParse(storeId) ?? storeId,
          'per_page': perPage,
          'page': page,
        },
      );
      final raw = response.data;
      final data = raw is Map<String, dynamic> ? raw['data'] : null;
      if (data is! Map<String, dynamic>) {
        throw const FormatException('Expected reviews page');
      }
      final rawItems = data['items'];
      final items = rawItems is List
          ? rawItems
                .whereType<Map<String, dynamic>>()
                .map(ReviewDto.fromJson)
                .toList()
          : <ReviewDto>[];
      final meta = data['meta'];
      int readInt(String key, int fallback) =>
          meta is Map ? (int.tryParse('${meta[key]}') ?? fallback) : fallback;
      return PageResult<ReviewDto>(
        items: items,
        currentPage: readInt('current_page', page),
        lastPage: readInt('last_page', page),
      );
    } on DioException catch (e) {
      throw DioErrorMapper.map(e);
    }
  }
}

// ── LEGACY (C15): unused members removed from `abstract class RestaurantRemoteDataSource` ──
// Original code from HEAD, commented out. Uncomment inside the class to restore.
//   Future<PageResponseRestaurantDto> getRestaurants({
//     int page = 0,
//     int size = 20,
//     String? categoryId,
//   });
//
//   @override
//   Future<PageResponseRestaurantDto> getRestaurants({
//     int page = 0,
//     int size = 20,
//     String? categoryId,
//   }) async {
//     try {
//       final queryParams = <String, dynamic>{'page': page, 'size': size};
//       if (categoryId != null && categoryId.isNotEmpty) {
//         queryParams['categoryId'] = categoryId;
//       }
//       final response = await _dio.get<dynamic>(
//         ApiEndpoints.restaurants,
//         queryParameters: queryParams,
//       );
//       final raw = response.data;
//       if (raw is! Map<String, dynamic>) {
//         throw const FormatException('Expected paginated response');
//       }
//       return PageResponseRestaurantDto.fromJson(raw);
//     } on DioException catch (e) {
//       throw DioErrorMapper.map(e);
//     }
//   }
//
//   Future<RestaurantDto> getRestaurantDetail(String id);
//
//   @override
//   Future<RestaurantDto> getRestaurantDetail(String id) async {
//     try {
//       final response = await _dio.get<dynamic>(
//         ApiEndpoints.restaurantDetails(id),
//       );
//       final raw = response.data;
//       if (raw is! Map<String, dynamic>) {
//         throw const FormatException('Expected restaurant object');
//       }
//       final dto = RestaurantDto.fromJson(raw);
//       StoreAddressCache.set(id, dto.address);
//       StoreAddressCache.set(dto.id, dto.address);
//       return dto;
//     } on DioException catch (e) {
//       throw DioErrorMapper.map(e);
//     }
//   }
//
//   Future<List<BranchDto>> getBranches(String restaurantId);
//
//   @override
//   Future<List<BranchDto>> getBranches(String restaurantId) async {
//     try {
//       final response = await _dio.get<dynamic>(
//         ApiEndpoints.restaurantBranches(restaurantId),
//       );
//       final raw = response.data;
//       if (raw is! List) {
//         throw const FormatException('Expected list of branches');
//       }
//       return raw
//           .map((json) => BranchDto.fromJson(json as Map<String, dynamic>))
//           .toList();
//     } on DioException catch (e) {
//       throw DioErrorMapper.map(e);
//     }
//   }
//
//   Future<List<OfferDto>> getOffers(String restaurantId);
//
//   @override
//   Future<List<OfferDto>> getOffers(String restaurantId) async {
//     try {
//       final response = await _dio.get<dynamic>(
//         ApiEndpoints.restaurantOffers(restaurantId),
//       );
//       final raw = response.data;
//       if (raw is! List) {
//         throw const FormatException('Expected list of offers');
//       }
//       return raw
//           .map((json) => OfferDto.fromJson(json as Map<String, dynamic>))
//           .toList();
//     } on DioException catch (e) {
//       throw DioErrorMapper.map(e);
//     }
//   }
//
