import 'dart:io';

import 'package:e_commerce_client/presentation/blocs/address/address_bloc.dart';
import 'package:e_commerce_client/presentation/screens/auth/login_screen.dart';
import 'package:e_commerce_client/presentation/screens/address/pick_address_screen.dart';
import 'package:e_commerce_client/presentation/screens/cart/cart_screen.dart';
import 'package:e_commerce_client/presentation/screens/checkout/checkout_screen.dart';
import 'package:e_commerce_client/presentation/screens/home_screen.dart';
import 'package:e_commerce_client/presentation/screens/product/product_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';

import 'checkout_flow_test_app.dart';

void main() {
  patrolTest(
    'Full flow → Login → Add product to cart → Pick address → Checkout',
    ($) async {
      final harness = CheckoutFlowTestHarness();
      await harness.setUp();
      addTearDown(harness.dispose);
      await $.pumpWidget(harness.app);
      await $.pumpAndSettle(timeout: const Duration(seconds: 10));

      expect($(LoginScreen), findsOneWidget);

      await $(#emailField).enterText('test@example.com');
      await $(#passwordField).enterText('password123');
      await $(#loginButton).tap();
      await $(
        HomeScreen,
      ).waitUntilVisible(timeout: const Duration(seconds: 10));

      const productName =
          'NEW SEALED Samsung Galaxy S23 Ultra 5G SM-S918U 1T/256GB/512GB Factory Unlocked';
      await $.scrollUntilVisible(finder: $(productName));
      await $(productName).tap();
      await $(
        ProductDetailScreen,
      ).waitUntilVisible(timeout: const Duration(seconds: 10));

      await $.scrollUntilVisible(finder: $('Add To Cart'));
      await $('Add To Cart').tap();
      await $(
        'Add to cart',
      ).waitUntilVisible(timeout: const Duration(seconds: 10));
      await $('Add to cart').tap();
      await $(
        'Added to cart',
      ).waitUntilVisible(timeout: const Duration(seconds: 10));

      await $(Icons.shopping_bag_outlined).tap();
      await $(
        CartScreen,
      ).waitUntilVisible(timeout: const Duration(seconds: 10));
      expect($(productName), findsOneWidget);
      expect($('Quantity: 1'), findsOneWidget);

      await $.scrollUntilVisible(finder: $('PROCEED TO CHECKOUT'));
      await $('PROCEED TO CHECKOUT').tap();
      await $(
        CheckoutScreen,
      ).waitUntilVisible(timeout: const Duration(seconds: 10));

      await $.scrollUntilVisible(finder: $('Edit on Map'));
      await $('Edit on Map').tap();
      await $(
        AddressPickerScreen,
      ).waitUntilVisible(timeout: const Duration(seconds: 10));

      if (!Platform.isAndroid) {
        harness.addressBloc.add(const MapViewCreated(mapViewId: 7));
      }

      await $(
        'Kuala Lumpur City Centre, Malaysia',
      ).waitUntilVisible(timeout: const Duration(seconds: 10));
      harness.addressBloc.add(
        const MapCoordinateUpdated(latitude: 3.140000, longitude: 101.690000),
      );
      await $(
        'Bukit Bintang, Malaysia',
      ).waitUntilVisible(timeout: const Duration(seconds: 10));

      await $('Confirm Address').tap(settlePolicy: SettlePolicy.noSettle);
      await $(
        CheckoutScreen,
      ).waitUntilVisible(timeout: const Duration(seconds: 10));
      expect(
        harness.updatedAddress?.formattedAddress,
        'Bukit Bintang, Malaysia',
      );
      await Future<void>.delayed(const Duration(seconds: 1));


      await $.scrollUntilVisible(finder: $('Order Summary'));
      expect($('Subtotal'), findsOneWidget);
      expect($('\$481.99'), findsOneWidget);
      expect($('Curated Shipping'), findsOneWidget);
      expect($('\$5.00'), findsOneWidget);
      expect($('\$486.99'), findsOneWidget);
      await Future<void>.delayed(const Duration(seconds: 2));},
  );
}
