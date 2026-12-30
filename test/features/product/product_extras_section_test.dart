import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_app/features/cart/domain/entities/cart_extra_item.dart';
import 'package:food_user_app/features/cart/presentation/cubit/cart_extras_cubit.dart';
import 'package:food_user_app/features/cart/presentation/cubit/cart_extras_state.dart';
import 'package:food_user_app/features/product/presentation/widgets/product_extras_section.dart';
import 'package:food_user_app/l10n/app_localizations.dart';
import 'package:mocktail/mocktail.dart';

class MockCartExtrasCubit extends MockCubit<CartExtrasState>
    implements CartExtrasCubit {}

void main() {
  late MockCartExtrasCubit mockCartExtrasCubit;

  setUp(() {
    mockCartExtrasCubit = MockCartExtrasCubit();
  });

  Widget buildTestableWidget(Widget child) {
    return MaterialApp(
      locale: const Locale('ar'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: BlocProvider<CartExtrasCubit>.value(
          value: mockCartExtrasCubit,
          child: child,
        ),
      ),
    );
  }

  group('ProductExtrasSection Widget Tests', () {
    testWidgets('renders SizedBox.shrink when extras list is empty', (tester) async {
      when(() => mockCartExtrasCubit.state).thenReturn(
        const CartExtrasState(items: []),
      );

      await tester.pumpWidget(
        buildTestableWidget(
          ProductExtrasSection(
            selectedQuantities: const {},
            onQuantityChanged: (_, _) {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('إضافة شئ اخر ؟'), findsNothing);
      expect(find.text('اختر ما يناسبك من الإضافات'), findsNothing);
      expect(find.byType(ListView), findsNothing);
    });

    testWidgets('renders title, subtitle and cards when extras list is not empty', (tester) async {
      const items = [
        CartExtraItem(
          id: 1,
          name: 'مياه معدنية',
          basePrice: 15.0,
          priceAfterDiscount: 10.0,
        ),
        CartExtraItem(
          id: 2,
          name: 'بطاطس مقلية',
          basePrice: 25.0,
          priceAfterDiscount: 25.0,
        ),
      ];

      when(() => mockCartExtrasCubit.state).thenReturn(
        const CartExtrasState(items: items),
      );

      await tester.pumpWidget(
        buildTestableWidget(
          ProductExtrasSection(
            selectedQuantities: const {},
            onQuantityChanged: (_, _) {},
          ),
        ),
      );
      await tester.pump();

      expect(find.text('إضافة شئ اخر ؟'), findsOneWidget);
      expect(find.text('اختر ما يناسبك من الإضافات'), findsOneWidget);
      expect(find.text('مياه معدنية'), findsOneWidget);
      expect(find.text('بطاطس مقلية'), findsOneWidget);
    });

    testWidgets('renders add button as a 28x28 rectangle with rounded corners', (tester) async {
      const items = [
        CartExtraItem(
          id: 1,
          name: 'مياه معدنية',
          basePrice: 15.0,
          priceAfterDiscount: 10.0,
        ),
      ];

      when(() => mockCartExtrasCubit.state).thenReturn(
        const CartExtrasState(items: items),
      );

      await tester.pumpWidget(
        buildTestableWidget(
          ProductExtrasSection(
            selectedQuantities: const {},
            onQuantityChanged: (_, _) {},
          ),
        ),
      );
      await tester.pump();

      final buttonContainers =
          tester.widgetList<Container>(find.byType(Container)).where((container) {
        final constraints = container.constraints;
        return constraints?.minWidth == 28 && constraints?.minHeight == 28;
      });

      expect(buttonContainers, isNotEmpty);
      final buttonContainer = buttonContainers.first;
      final decoration = buttonContainer.decoration as BoxDecoration?;
      expect(decoration, isNotNull);
      expect(decoration!.shape, equals(BoxShape.rectangle));
      expect(decoration.borderRadius, equals(BorderRadius.circular(4)));
    });

    testWidgets('tapping add, increment and decrement updates local selection via callback', (tester) async {
      const items = [
        CartExtraItem(
          id: 1,
          name: 'مياه معدنية',
          basePrice: 15.0,
          priceAfterDiscount: 10.0,
          stockQuantity: 2,
        ),
      ];

      when(() => mockCartExtrasCubit.state).thenReturn(
        const CartExtrasState(items: items),
      );

      final Map<int, int> selected = {};

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return buildTestableWidget(
              ProductExtrasSection(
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
              ),
            );
          },
        ),
      );
      await tester.pump();

      // Add -> 1
      await tester.tap(find.byKey(const ValueKey('extra_add_1')));
      await tester.pump();
      expect(selected[1], 1);
      expect(find.text('1'), findsOneWidget);

      // Increment -> 2 (max stock)
      await tester.tap(find.byKey(const ValueKey('extra_increment_1')));
      await tester.pump();
      expect(selected[1], 2);
      expect(find.text('2'), findsOneWidget);

      // Increment again -> capped at stock 2
      await tester.tap(find.byKey(const ValueKey('extra_increment_1')));
      await tester.pump();
      expect(selected[1], 2);

      // Decrement -> 1
      await tester.tap(find.byKey(const ValueKey('extra_decrement_1')));
      await tester.pump();
      expect(selected[1], 1);

      // Decrement -> removed
      await tester.tap(find.byKey(const ValueKey('extra_decrement_1')));
      await tester.pump();
      expect(selected.containsKey(1), isFalse);
      expect(find.byKey(const ValueKey('extra_add_1')), findsOneWidget);
    });

    testWidgets('respects quantities already in cart when enforcing stock limit', (tester) async {
      const items = [
        CartExtraItem(
          id: 5,
          name: 'كولا كانز',
          basePrice: 20.0,
          priceAfterDiscount: 20.0,
          stockQuantity: 3,
        ),
      ];

      when(() => mockCartExtrasCubit.state).thenReturn(
        const CartExtrasState(items: items),
      );

      final Map<int, int> selected = {};

      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            return buildTestableWidget(
              ProductExtrasSection(
                selectedQuantities: selected,
                cartQuantities: const {5: 2},
                onQuantityChanged: (item, qty) {
                  setState(() {
                    if (qty <= 0) {
                      selected.remove(item.id);
                    } else {
                      selected[item.id] = qty;
                    }
                  });
                },
              ),
            );
          },
        ),
      );
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('extra_add_5')));
      await tester.pump();
      expect(selected[5], 1);

      // Remaining stock is 3 - 2 = 1, so cannot increment to 2
      await tester.tap(find.byKey(const ValueKey('extra_increment_5')));
      await tester.pump();
      expect(selected[5], 1);
    });
  });
}
