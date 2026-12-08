import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_app/core/errors/failures.dart';
import 'package:food_user_app/core/usecases/usecase.dart';
import 'package:food_user_app/features/payment/data/models/payment_card_dto.dart';
import 'package:food_user_app/features/payment/data/models/save_card_request_dto.dart';
import 'package:food_user_app/features/payment/domain/entities/payment_card.dart';
import 'package:food_user_app/features/payment/domain/usecases/delete_card_usecase.dart';
import 'package:food_user_app/features/payment/domain/usecases/get_saved_cards_usecase.dart';
import 'package:food_user_app/features/payment/domain/usecases/save_card_usecase.dart';
import 'package:food_user_app/features/payment/presentation/cubit/payment_method_cubit.dart';
import 'package:food_user_app/features/payment/presentation/cubit/payment_method_state.dart';
import 'package:mocktail/mocktail.dart';

class _MockGetCards extends Mock implements GetSavedCardsUseCase {}

class _MockSaveCard extends Mock implements SaveCardUseCase {}

class _MockDeleteCard extends Mock implements DeleteCardUseCase {}

void main() {
  group('SaveCardRequestDto (P4)', () {
    test('never sends the CVV', () {
      const dto = SaveCardRequestDto(
        cardNumber: '4111111111111111',
        expiryDate: '12/2026',
      );
      final json = dto.toJson();
      expect(json.containsKey('cvv'), isFalse);
      expect(json['card_number'], '4111111111111111');
      expect(json['expiry_date'], '12/2026');
    });

    test('Q7: only card_number + expiry_date (no is_default)', () {
      const dto = SaveCardRequestDto(cardNumber: '4111', expiryDate: '12/26');
      expect(dto.toJson().keys, unorderedEquals(['card_number', 'expiry_date']));
    });

    test('Q7: expiry is always sent as MM/YYYY', () {
      expect(SaveCardRequestDto.apiExpiry('12/26'), '12/2026');
      expect(SaveCardRequestDto.apiExpiry(' 03/2031 '), '03/2031');
      const dto = SaveCardRequestDto(cardNumber: '4111', expiryDate: '07/29');
      expect(dto.toJson()['expiry_date'], '07/2029');
    });
  });

  group('PaymentCardDto (P1/P3)', () {
    test('ignores card_number and uses card_number_masked', () {
      final card = PaymentCardDto.fromJson(const {
        'id': 1,
        'card_number': '1234040403030303',
        'card_number_masked': '**** **** **** 0303',
        'last_four': '0303',
        'expiry_date': '12/2026',
      }).toEntity();

      expect(card.displayNumber, '**** **** **** 0303');
      expect(card.props.contains('1234040403030303'), isFalse);
      expect(card.expMonth, 12);
      expect(card.expYear, 2026);
    });

    test('falls back to last_four when masked number is missing', () {
      final card = PaymentCardDto.fromJson(const {
        'id': 2,
        'last_four': '4242',
      }).toEntity();
      expect(card.displayNumber, '**** 4242');
    });
  });

  group('PaymentMethodCubit (P5)', () {
    late _MockGetCards getCards;
    late _MockSaveCard saveCard;
    late _MockDeleteCard deleteCard;
    late PaymentMethodCubit cubit;

    const existing = PaymentCard(id: '1', last4: '0303');
    const params = SaveCardParams(
      request: SaveCardRequestDto(cardNumber: '4111', expiryDate: '12/2026'),
    );

    setUpAll(() {
      registerFallbackValue(params);
      registerFallbackValue(const DeleteCardParams(cardId: '0'));
      registerFallbackValue(NoParams());
    });

    setUp(() async {
      getCards = _MockGetCards();
      saveCard = _MockSaveCard();
      deleteCard = _MockDeleteCard();
      when(() => getCards(any()))
          .thenAnswer((_) async => const Right([existing]));
      cubit = PaymentMethodCubit(
        getSavedCardsUseCase: getCards,
        saveCardUseCase: saveCard,
        deleteCardUseCase: deleteCard,
      );
      await cubit.fetchSavedCards();
    });

    tearDown(() => cubit.close());

    test('saveCard returns the backend message and keeps the list', () async {
      when(() => saveCard(any())).thenAnswer(
        (_) async => const Left(ServerFailure('رقم البطاقة غير صحيح')),
      );

      final error = await cubit.saveCard(params);

      expect(error, 'رقم البطاقة غير صحيح');
      expect(cubit.state, const PaymentMethodState.loaded([existing]));
    });

    test('saveCard returns null and appends the card on success', () async {
      const added = PaymentCard(id: '2', last4: '1111');
      when(() => saveCard(any())).thenAnswer((_) async => const Right(added));

      final error = await cubit.saveCard(params);

      expect(error, isNull);
      expect(
        cubit.state,
        const PaymentMethodState.loaded([existing, added]),
      );
    });

    test('deleteCard rolls back and returns the message on failure', () async {
      when(() => deleteCard(any()))
          .thenAnswer((_) async => const Left(ServerFailure('فشل الحذف')));

      final error = await cubit.deleteCard('1');

      expect(error, 'فشل الحذف');
      expect(cubit.state, const PaymentMethodState.loaded([existing]));
    });
  });
}
