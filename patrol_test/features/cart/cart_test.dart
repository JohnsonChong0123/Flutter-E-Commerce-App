import 'package:e_commerce_client/presentation/screens/cart/cart_screen.dart';
import 'package:e_commerce_client/presentation/screens/checkout/checkout_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'cart_test_app.dart';

void main() {
  patrolTest('Cart → Review items and proceed to checkout', ($) async {
    final harness = CartTestHarness();
    addTearDown(harness.dispose);
    await $.pumpWidget(harness.app);
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    expect($(CartScreen), findsOneWidget);
    expect($('YOUR BAG'), findsOneWidget);
    expect(
      $(
        'NEW SEALED Samsung Galaxy S23 Ultra 5G SM-S918U 1T/256GB/512GB Factory Unlocked',
      ),
      findsOneWidget,
    );
    expect($('Quantity: 1'), findsOneWidget);

    await $.scrollUntilVisible(finder: $('PROCEED TO CHECKOUT'));
    expect($('Subtotal'), findsOneWidget);
    expect($('Shipping'), findsOneWidget);
    expect($('\$486.99'), findsOneWidget);

    await $('PROCEED TO CHECKOUT').tap();
    await $(CheckoutScreen).waitUntilVisible();
    expect($('Checkout'), findsOneWidget);

    await $.scrollUntilVisible(finder: $('Order Summary'));
    expect($('Subtotal'), findsOneWidget);
    expect($('\$481.99'), findsOneWidget);
    expect($('Curated Shipping'), findsOneWidget);
    expect($('\$5.00'), findsOneWidget);
    expect($('\$486.99'), findsOneWidget);
    await Future<void>.delayed(const Duration(seconds: 2));
  });

  patrolTest('Cart → Update item quantity and totals', ($) async {
    final harness = CartTestHarness();
    addTearDown(harness.dispose);
    await $.pumpWidget(harness.app);
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    await $(Icons.add).tap();
    await $('Quantity: 2').waitUntilVisible();
    await $.scrollUntilVisible(finder: $('\$969.98'));
    await $('\$969.98').waitUntilVisible();
    expect($('\$6.00'), findsOneWidget);

    await $.scrollUntilVisible(finder: $(Icons.remove));
    await $(Icons.remove).tap();
    await $('Quantity: 1').waitUntilVisible();
    await $.scrollUntilVisible(finder: $('\$486.99'));
    await $('\$486.99').waitUntilVisible();
    await Future<void>.delayed(const Duration(seconds: 2));
  });

  patrolTest('Cart → Select express shipping and update total', ($) async {
    final harness = CartTestHarness();
    addTearDown(harness.dispose);
    await $.pumpWidget(harness.app);
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    await $.scrollUntilVisible(finder: $('Express Shipping'));
    await $('Express Shipping').tap();
    await $.scrollUntilVisible(finder: $('\$491.99'));
    await $('\$491.99').waitUntilVisible();

    expect($('\$10.00'), findsWidgets);
    expect($('TOTAL'), findsOneWidget);
    await Future<void>.delayed(const Duration(seconds: 2));
  });

  patrolTest('Cart → Remove the final item → Show empty state', ($) async {
    final harness = CartTestHarness();
    addTearDown(harness.dispose);
    await $.pumpWidget(harness.app);
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    await $(Icons.close).tap();
    await $('Your bag is empty').waitUntilVisible();

    expect($('Your bag is empty'), findsOneWidget);
    expect($('SUMMARY'), findsNothing);
    await Future<void>.delayed(const Duration(seconds: 2));
  });
}
