import 'package:e_commerce_client/presentation/screens/product/product_details_screen.dart';
import 'package:e_commerce_client/presentation/screens/cart/cart_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'product_details_test_app.dart';

void main() {
  patrolTest('Product details → Show product information and specifications', (
    $,
  ) async {
    final harness = ProductDetailsTestHarness();
    addTearDown(harness.dispose);
    await $.pumpWidget(harness.app);
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    const productName =
        'NEW SEALED Samsung Galaxy S23 Ultra 5G SM-S918U 1T/256GB/512GB Factory Unlocked';

    expect($(ProductDetailScreen), findsOneWidget);
    expect($(productName), findsOneWidget);
    expect($('\$481.99'), findsOneWidget);
    expect($('NARRATIVE & COMPOSITION'), findsOneWidget);

    await $.scrollUntilVisible(finder: $('PRODUCT DETAILS'));
    await $('PRODUCT DETAILS').tap();
    await $.pumpAndSettle();
    await $.scrollUntilVisible(finder: $('Brand'));
    await $('Brand').waitUntilVisible();
    expect($('Samsung'), findsOneWidget);

    await $.scrollUntilVisible(finder: $('SHIPPING'));
    await $('SHIPPING').tap();
    await $.pumpAndSettle();
    await $.scrollUntilVisible(finder: $('Standard Shipping'));
    await $('Standard Shipping').waitUntilVisible();
    await $.scrollUntilVisible(finder: $('• Cost Type'));
    expect($('• Cost Type'), findsOneWidget);
    await Future<void>.delayed(const Duration(seconds: 2));
  });

  patrolTest('Product details → Add and remove from wishlist', ($) async {
    final harness = ProductDetailsTestHarness();
    addTearDown(harness.dispose);
    await $.pumpWidget(harness.app);
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    await $.scrollUntilVisible(finder: $(Icons.favorite_border));
    await $(Icons.favorite_border).tap();
    await $('Added to wishlist').waitUntilVisible();
    expect($(Icons.favorite), findsOneWidget);
    await Future<void>.delayed(const Duration(seconds: 2));

    await $(Icons.favorite).tap();
    await $('Removed from wishlist').waitUntilVisible();
    expect($(Icons.favorite_border), findsOneWidget);
    await Future<void>.delayed(const Duration(seconds: 2));
  });

  patrolTest('Product details → Select quantity and add to cart', ($) async {
    final harness = ProductDetailsTestHarness();
    addTearDown(harness.dispose);
    await $.pumpWidget(harness.app);
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    await $.scrollUntilVisible(finder: $('Add To Cart'));
    await $('Add To Cart').tap();
    await $('Quantity').waitUntilVisible();
    expect($('1'), findsOneWidget);

    await $(Icons.add).tap();
    expect($('2'), findsOneWidget);
    expect($('\$963.98'), findsOneWidget);

    await $(Icons.remove).tap();
    await $(Icons.remove).tap();
    expect($('1'), findsOneWidget);
    expect($('\$481.99'), findsWidgets);

    await $(Icons.add).tap();
    await $('Add to cart').tap();
    await $('Added to cart').waitUntilVisible();

    expect(harness.lastAddedProductId, 'v1|377049276589|645539111213');
    expect(harness.lastAddedQuantity, 2);
    await Future<void>.delayed(const Duration(seconds: 2));
  });

  patrolTest('Product details → Navigate to cart from app bar', ($) async {
    final harness = ProductDetailsTestHarness();
    addTearDown(harness.dispose);
    await $.pumpWidget(harness.app);
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    await $(Icons.shopping_bag_outlined).tap();
    await $(CartScreen).waitUntilVisible();

    expect($('YOUR BAG'), findsOneWidget);
    expect($('Your bag is empty'), findsOneWidget);
    await Future<void>.delayed(const Duration(seconds: 2));
  });
}
