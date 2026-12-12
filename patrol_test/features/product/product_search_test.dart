import 'package:e_commerce_client/presentation/blocs/product/product_bloc.dart';
import 'package:e_commerce_client/presentation/screens/product/product_details_screen.dart';
import 'package:e_commerce_client/presentation/screens/product/product_search_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'product_search_test_app.dart';

void main() {
  patrolTest('Product Search → Search Product → Open Product Details', (
    $,
  ) async {
    final harness = ProductSearchTestHarness();
    addTearDown(harness.dispose);
    await $.pumpWidget(harness.app);
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    expect($(ProductSearchScreen), findsOneWidget);

    await $(#productSearchBar).tap();
    await $(#productSearchBar).enterText('A');
    FocusManager.instance.primaryFocus?.unfocus();
    await $.pumpAndSettle(timeout: const Duration(seconds: 2));

    const iphoneProduct =
        'Apple iPhone 12 64/128GB - Fully Unlocked AT&T T-Mobile Verizon - All colors';

    await $.scrollUntilVisible(finder: $(iphoneProduct));

    await $(iphoneProduct).tap();
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    expect($(ProductDetailScreen), findsOneWidget);
  });

  patrolTest('Product Search → Search with no matches → Show empty state', (
    $,
  ) async {
    final harness = ProductSearchTestHarness();
    addTearDown(harness.dispose);
    await $.pumpWidget(harness.app);
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    expect($(ProductSearchScreen), findsOneWidget);

    await $(#productSearchBar).enterText('no matching product');
    await $.pump(const Duration(milliseconds: 400));
    await $.pumpAndSettle(timeout: const Duration(seconds: 5));

    expect($('No products found'), findsOneWidget);
  });

  patrolTest(
    'Product Search → Select category → Request products for category',
    ($) async {
      final harness = ProductSearchTestHarness();
      addTearDown(harness.dispose);
      await $.pumpWidget(harness.app);
      await $.pumpAndSettle(timeout: const Duration(seconds: 10));

      expect($(ProductSearchScreen), findsOneWidget);

      await $.scrollUntilVisible(finder: $('Apparel'));
      await $('Apparel').tap();
      await $.pumpAndSettle(timeout: const Duration(seconds: 5));

      expect(harness.requestedProductCategories.last, 'apparel');
    },
  );

  patrolTest('Product Search → Filter by price range → Reset filters', (
    $,
  ) async {
    final harness = ProductSearchTestHarness();
    addTearDown(harness.dispose);
    await $.pumpWidget(harness.app);
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    expect($(ProductSearchScreen), findsOneWidget);

    const iphoneProduct =
        'Apple iPhone 12 64/128GB - Fully Unlocked AT&T T-Mobile Verizon - All colors';
    const samsungProduct =
        'NEW SEALED Samsung Galaxy S23 Ultra 5G SM-S918U 1T/256GB/512GB Factory Unlocked';

    await $.scrollUntilVisible(finder: $(iphoneProduct));
    await $.scrollUntilVisible(finder: $(samsungProduct));
    expect($(iphoneProduct), findsOneWidget);
    expect($(samsungProduct), findsOneWidget);
    await Future<void>.delayed(const Duration(seconds: 2));

    await $.tester.drag(find.byType(CustomScrollView), const Offset(0, 1000));
    await $.pumpAndSettle();
    await $.scrollUntilVisible(finder: $('FILTER'));
    await $('FILTER').tap();
    await $('Filters').waitUntilVisible();
    await $(TextField).at(1).enterText('200');
    await $(TextField).at(2).enterText('300');
    await $('APPLY').tap();
    await $.pumpAndSettle(timeout: const Duration(seconds: 5));

    var state = harness.productBloc.state;
    expect(state, isA<ProductLoaded>());
    if (state is! ProductLoaded) {
      fail('Expected products to be loaded after applying filters');
    }
    expect(state.filteredProducts, hasLength(1));
    expect(state.filteredProducts.single.name, startsWith('Apple iPhone 12'));
    await $.scrollUntilVisible(finder: $(iphoneProduct));
    expect($(iphoneProduct), findsOneWidget);
    expect($(samsungProduct), findsNothing);
    await Future<void>.delayed(const Duration(seconds: 2));

    await $.tester.drag(find.byType(CustomScrollView), const Offset(0, 1000));
    await $.pumpAndSettle();
    await $.scrollUntilVisible(finder: $('FILTER'));
    await $('FILTER').tap();
    await $('RESET').tap();
    await $.pumpAndSettle(timeout: const Duration(seconds: 5));

    state = harness.productBloc.state;
    expect(state, isA<ProductLoaded>());
    if (state is! ProductLoaded) {
      fail('Expected products to be loaded after resetting filters');
    }
    expect(state.filteredProducts, hasLength(2));
    await $.scrollUntilVisible(finder: $(iphoneProduct));
    await $.scrollUntilVisible(finder: $(samsungProduct));
    expect($(iphoneProduct), findsOneWidget);
    expect($(samsungProduct), findsOneWidget);
    await Future<void>.delayed(const Duration(seconds: 2));
  });

  patrolTest('Product Search → Sort products by price ascending', ($) async {
    final harness = ProductSearchTestHarness();
    addTearDown(harness.dispose);
    await $.pumpWidget(harness.app);
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    expect($(ProductSearchScreen), findsOneWidget);

    const higherPricedProduct =
        'NEW SEALED Samsung Galaxy S23 Ultra 5G SM-S918U 1T/256GB/512GB Factory Unlocked';
    const lowerPricedProduct =
        'Apple iPhone 12 64/128GB - Fully Unlocked AT&T T-Mobile Verizon - All colors';

    await $.scrollUntilVisible(finder: $(higherPricedProduct));
    await $.scrollUntilVisible(finder: $(lowerPricedProduct));
    expect($(higherPricedProduct), findsOneWidget);
    expect($(lowerPricedProduct), findsOneWidget);
    await Future<void>.delayed(const Duration(seconds: 2));

    await $.tester.drag(find.byType(CustomScrollView), const Offset(0, 1000));
    await $.pumpAndSettle();
    await $.scrollUntilVisible(finder: $('SORT BY'));
    await $('SORT BY').tap();
    await $('Price: Low → High').tap();
    await $.pumpAndSettle(timeout: const Duration(seconds: 5));

    expect($('Price: Low → High'), findsOneWidget);

    await $.scrollUntilVisible(finder: $(lowerPricedProduct));
    await $.scrollUntilVisible(finder: $(higherPricedProduct));

    expect($(lowerPricedProduct), findsOneWidget);
    expect($(higherPricedProduct), findsOneWidget);
    expect($('\$219.00'), findsOneWidget);
    expect($('\$481.99'), findsOneWidget);

    final lowerPricedProductPosition = $.tester.getTopLeft(
      find.text(lowerPricedProduct),
    );
    final higherPricedProductPosition = $.tester.getTopLeft(
      find.text(higherPricedProduct),
    );
    expect(
      lowerPricedProductPosition.dx,
      lessThan(higherPricedProductPosition.dx),
    );

    await Future<void>.delayed(const Duration(seconds: 2));
  });
}
