import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_app/features/cart/domain/entities/cart_extra_item.dart';
import 'package:food_user_app/features/cart/domain/usecases/add_to_cart_usecase.dart';
import 'package:food_user_app/features/cart/domain/usecases/get_cart_extras_usecase.dart';
import 'package:food_user_app/features/cart/presentation/cubit/cart_extras_cubit.dart';
import 'package:food_user_app/features/cart/presentation/cubit/cart_extras_state.dart';
import 'package:food_user_app/features/product/presentation/widgets/product_extras_section.dart';
import 'package:food_user_app/l10n/app_localizations.dart';
import 'package:mocktail/mocktail.dart';

class _MockAddToCartUseCase extends Mock implements AddToCartUseCase {}

class _MockGetCartExtrasUseCase extends Mock implements GetCartExtrasUseCase {}

void main() {
  setUpAll(() {
    registerFallbackValue(
      const AddToCartParams(productId: '1', quantity: 1, optionValueIds: []),
    );
  });

  late _MockAddToCartUseCase mockAddToCart;
  late _MockGetCartExtrasUseCase mockGetCartExtras;
  late CartExtrasCubit cartExtrasCubit;

  const extraItem = CartExtraItem(
    id: 10,
    name: 'كولا كانز',
    basePrice: 20.0,
    priceAfterDiscount: 15.0,
  );

  setUp(() {
    mockAddToCart = _MockAddToCartUseCase();
    mockGetCartExtras = _MockGetCartExtrasUseCase();
    cartExtrasCubit = CartExtrasCubit(
      getCartExtrasUseCase: mockGetCartExtras,
      addToCartUseCase: mockAddToCart,
    );
  });

  tearDown(() {
    cartExtrasCubit.close();
  });

  testWidgets('does not call addToCart when selecting extras locally', (tester) async {
    cartExtrasCubit.emit(const CartExtrasState(items: [extraItem]));

    final Map<int, int> selected = {};

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('ar'),
        home: Scaffold(
          body: BlocProvider<CartExtrasCubit>.value(
            value: cartExtrasCubit,
            child: StatefulBuilder(
              builder: (context, setState) {
                return ProductExtrasSection(
                  selectedQuantities: selected,
                  onQuantityChanged: (item, qty) {
                    setState(() {
                      if (qty <= 0) {
                        selected.remove(item.id);
                      } else {
                        selected[item.id] = qty;
                      }
                    });
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('extra_add_10')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('extra_increment_10')));
    await tester.pump(const Duration(milliseconds: 600));

    expect(selected[10], 2);
    expect(find.text('2'), findsOneWidget);
    verifyNever(() => mockAddToCart(any()));
  });
}
