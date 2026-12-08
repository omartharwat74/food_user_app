import 'package:dio/dio.dart';
import 'package:food_user_app/core/constants/api_endpoints.dart';
import 'package:food_user_app/features/payment/data/models/payment_card_dto.dart';
import 'package:food_user_app/features/payment/data/models/save_card_request_dto.dart';
// LEGACY (C15): import 'package:food_user_app/features/payment/data/models/checkout_request_dto.dart';
// LEGACY (C15): import 'package:food_user_app/features/payment/data/models/checkout_response_dto.dart';

abstract class PaymentRemoteDataSource {
  Future<List<PaymentCardDto>> getSavedCards();
  Future<PaymentCardDto> saveCard(SaveCardRequestDto request);
  Future<void> deleteCard(String cardId);
}

class PaymentRemoteDataSourceImpl implements PaymentRemoteDataSource {
  final Dio dio;

  PaymentRemoteDataSourceImpl(this.dio);

  @override
  Future<List<PaymentCardDto>> getSavedCards() async {
    final response = await dio.get(ApiEndpoints.userCardsAll);
    final raw = response.data;
    if (raw is! Map<String, dynamic> || !raw.containsKey('data')) {
      throw const FormatException('Expected unified envelope');
    }
    final data = raw['data'];
    if (data is! List) return [];
    return data.map((json) => PaymentCardDto.fromJson(json)).toList();
  }

  @override
  Future<PaymentCardDto> saveCard(SaveCardRequestDto request) async {
    final response = await dio.post(
      ApiEndpoints.userCardsCreate,
      data: FormData.fromMap(request.toJson()),
    );
    final raw = response.data;
    if (raw is! Map<String, dynamic> || !raw.containsKey('data')) {
      throw const FormatException('Expected unified envelope');
    }
    return PaymentCardDto.fromJson(raw['data']);
  }

  @override
  Future<void> deleteCard(String cardId) async {
    await dio.delete(ApiEndpoints.userCardDelete(cardId));
  }
}

// ── LEGACY (C15): unused members removed from `abstract class PaymentRemoteDataSource` ──
// Original code from HEAD, commented out. Uncomment inside the class to restore.
//   Future<CheckoutResponseDto> checkout(CheckoutRequestDto request);
//
//   @override
//   Future<CheckoutResponseDto> checkout(CheckoutRequestDto request) async {
//     final response = await dio.post(
//       ApiEndpoints.checkout,
//       data: request.toJson(),
//     );
//     return CheckoutResponseDto.fromJson(response.data);
//   }
//
