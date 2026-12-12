import 'package:e_commerce_client/core/errors/failure.dart';
import 'package:e_commerce_client/core/routes/app_router.dart';
import 'package:e_commerce_client/core/themes/app_theme.dart';
import 'package:e_commerce_client/domain/entity/cart/cart_entity.dart';
import 'package:e_commerce_client/domain/entity/money/money_entity.dart';
import 'package:e_commerce_client/domain/entity/shipping/shipping_option_entity.dart';
import 'package:e_commerce_client/domain/repositories/cart_repository.dart';
import 'package:e_commerce_client/domain/repositories/user_repository.dart';
import 'package:e_commerce_client/domain/usecases/cart/add_to_cart.dart';
import 'package:e_commerce_client/domain/usecases/cart/clear_cart.dart';
import 'package:e_commerce_client/domain/usecases/cart/get_cart.dart';
import 'package:e_commerce_client/domain/usecases/cart/remove_cart_item.dart';
import 'package:e_commerce_client/domain/usecases/cart/update_cart.dart';
import 'package:e_commerce_client/domain/usecases/user/get_user_location.dart';
import 'package:e_commerce_client/domain/usecases/user/update_address.dart';
import 'package:e_commerce_client/presentation/blocs/cart/cart_bloc.dart';
import 'package:e_commerce_client/presentation/blocs/checkout/checkout_bloc.dart';
import 'package:e_commerce_client/presentation/blocs/payment/payment_bloc.dart';
import 'package:e_commerce_client/presentation/cubits/user/user_cubit.dart';
import 'package:e_commerce_client/presentation/models/checkout_data.dart';
import 'package:e_commerce_client/presentation/screens/cart/cart_screen.dart';
import 'package:e_commerce_client/presentation/screens/checkout/checkout_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' hide State;
import 'package:go_router/go_router.dart';

import 'package:e_commerce_client/domain/entity/location_entity.dart';
import '../../../test/fixtures/cart/cart_fixtures.dart';

class CartTestHarness {
  final _FakeCartRepository _cartRepository = _FakeCartRepository();
  final _FakeUserRepository _userRepository = _FakeUserRepository();

  late final CartBloc cartBloc = CartBloc(
    addToCart: AddToCart(_cartRepository),
    getCart: GetCart(_cartRepository),
    removeCartItem: RemoveCartItem(_cartRepository),
    clearCart: ClearCart(_cartRepository),
    updateCart: UpdateCart(_cartRepository),
  );
  late final CheckoutBloc checkoutBloc = CheckoutBloc();
  late final PaymentBloc paymentBloc = PaymentBloc();
  late final UserCubit userCubit = UserCubit(
    updateUserAddress: UpdateAddress(_userRepository),
    getUserLocation: GetUserLocation(_userRepository),
  );
  late final CartTestApp app = CartTestApp(
    cartBloc: cartBloc,
    checkoutBloc: checkoutBloc,
    paymentBloc: paymentBloc,
    userCubit: userCubit,
  );

  Future<void> dispose() async {
    await Future.wait([
      cartBloc.close(),
      checkoutBloc.close(),
      paymentBloc.close(),
      userCubit.close(),
    ]);
  }
}

class CartTestApp extends StatefulWidget {
  const CartTestApp({
    required this.cartBloc,
    required this.checkoutBloc,
    required this.paymentBloc,
    required this.userCubit,
    super.key,
  });

  final CartBloc cartBloc;
  final CheckoutBloc checkoutBloc;
  final PaymentBloc paymentBloc;
  final UserCubit userCubit;

  @override
  State<CartTestApp> createState() => _CartTestAppState();
}

class _CartTestAppState extends State<CartTestApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = GoRouter(
      initialLocation: AppRouter.cart,
      routes: [
        GoRoute(
          path: AppRouter.cart,
          name: AppRouter.cartName,
          builder: (context, state) => const CartScreen(),
        ),
        GoRoute(
          path: AppRouter.checkout,
          name: AppRouter.checkoutName,
          builder: (context, state) {
            final checkoutData = state.extra;
            if (checkoutData is! CheckoutData) {
              return const Scaffold(
                body: Center(child: Text('Missing checkout data')),
              );
            }

            return CheckoutScreen(checkoutData: checkoutData);
          },
        ),
      ],
    );
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: widget.cartBloc),
        BlocProvider.value(value: widget.checkoutBloc),
        BlocProvider.value(value: widget.paymentBloc),
        BlocProvider.value(value: widget.userCubit),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: _router,
      ),
    );
  }
}

class _FakeUserRepository implements UserRepository {
  @override
  Future<Either<Failure, Unit>> updateUserAddress({
    required String address,
    required double latitude,
    required double longitude,
  }) async => right(unit);

  @override
  Future<Either<Failure, LocationEntity>> getUserLocation() async => right(
    const LocationEntity(
      address: 'Test address',
      latitude: 3.15,
      longitude: 101.7,
    ),
  );
}

class _FakeCartRepository implements CartRepository {
  static const _shippingOptions = [
    ShippingOptionEntity(
      shippingServiceCode: 'STANDARD',
      type: 'Standard Shipping',
      shippingCost: MoneyEntity(value: 5, currency: 'USD'),
      additionalShippingCostPerUnit: MoneyEntity(value: 1, currency: 'USD'),
      shippingCostType: 'FIXED',
    ),
    ShippingOptionEntity(
      shippingServiceCode: 'EXPRESS',
      type: 'Express Shipping',
      shippingCost: MoneyEntity(value: 10, currency: 'USD'),
      additionalShippingCostPerUnit: MoneyEntity(value: 2, currency: 'USD'),
      shippingCostType: 'FIXED',
    ),
  ];

  late CartEntity _cart = _initialCart();

  CartEntity _initialCart() {
    final item = tCartItemEntity.copyWith(
      quantity: 1,
      shippingOptions: _shippingOptions,
    );

    return CartEntity(
      id: tCartEntity.id,
      items: [item],
      cartTotal: item.totalPrice,
    );
  }

  @override
  Future<Either<Failure, Unit>> addToCart({
    required String productId,
    required int quantity,
  }) async => right(unit);

  @override
  Future<Either<Failure, CartEntity>> getCart() async => right(_cart);

  @override
  Future<Either<Failure, Unit>> removeCartItem(String productId) async {
    final items = _cart.items
        .where((item) => item.productId != productId)
        .toList();
    _cart = _cart.copyWith(
      items: items,
      cartTotal: items.fold<double>(
        0.0,
        (total, item) => total + (item.totalPrice),
      ),
    );
    return right(unit);
  }

  @override
  Future<Either<Failure, Unit>> clearCart() async {
    _cart = _cart.copyWith(items: const [], cartTotal: 0);
    return right(unit);
  }

  @override
  Future<Either<Failure, Unit>> updateCart({
    required String productId,
    required int quantity,
  }) async {
    _cart = _cart.updateQuantityAndTotal(productId, quantity);
    return right(unit);
  }
}
