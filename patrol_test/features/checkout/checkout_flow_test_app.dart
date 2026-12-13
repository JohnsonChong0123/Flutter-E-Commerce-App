import 'dart:async';

import 'package:e_commerce_client/core/errors/failure.dart';
import 'package:e_commerce_client/core/routes/app_router.dart';
import 'package:e_commerce_client/core/themes/app_theme.dart';
import 'package:e_commerce_client/data/models/map/map_coord_update.dart';
import 'package:e_commerce_client/data/sources/remote/map_remote_data.dart';
import 'package:e_commerce_client/domain/entity/address/address_entity.dart';
import 'package:e_commerce_client/domain/entity/cart/cart_entity.dart';
import 'package:e_commerce_client/domain/entity/cart/cart_item_entity.dart';
import 'package:e_commerce_client/domain/entity/location_entity.dart';
import 'package:e_commerce_client/domain/entity/money/money_entity.dart';
import 'package:e_commerce_client/domain/entity/product/product_details_entity.dart';
import 'package:e_commerce_client/domain/entity/product/product_summary_entity.dart';
import 'package:e_commerce_client/domain/entity/shipping/shipping_option_entity.dart';
import 'package:e_commerce_client/domain/entity/user_entity.dart';
import 'package:e_commerce_client/domain/entity/wishlist/wishlist_entity.dart';
import 'package:e_commerce_client/domain/repositories/cart_repository.dart';
import 'package:e_commerce_client/domain/repositories/map_repository.dart';
import 'package:e_commerce_client/domain/repositories/product_repository.dart';
import 'package:e_commerce_client/domain/repositories/user_repository.dart';
import 'package:e_commerce_client/domain/repositories/wishlist_repository.dart';
import 'package:e_commerce_client/domain/usecases/cart/add_to_cart.dart';
import 'package:e_commerce_client/domain/usecases/cart/clear_cart.dart';
import 'package:e_commerce_client/domain/usecases/cart/get_cart.dart';
import 'package:e_commerce_client/domain/usecases/cart/remove_cart_item.dart';
import 'package:e_commerce_client/domain/usecases/cart/update_cart.dart';
import 'package:e_commerce_client/domain/usecases/address/reverse_geocode.dart';
import 'package:e_commerce_client/domain/usecases/product/get_product_by_id.dart';
import 'package:e_commerce_client/domain/usecases/product/get_products.dart';
import 'package:e_commerce_client/domain/usecases/user/get_user_location.dart';
import 'package:e_commerce_client/domain/usecases/user/update_address.dart';
import 'package:e_commerce_client/domain/usecases/wishlist/add_wishlist.dart';
import 'package:e_commerce_client/domain/usecases/wishlist/clear_wishlist.dart';
import 'package:e_commerce_client/domain/usecases/wishlist/get_wishlist.dart';
import 'package:e_commerce_client/domain/usecases/wishlist/remove_wishlist.dart';
import 'package:e_commerce_client/presentation/blocs/auth/auth_bloc.dart';
import 'package:e_commerce_client/presentation/blocs/address/address_bloc.dart';
import 'package:e_commerce_client/presentation/blocs/cart/cart_bloc.dart';
import 'package:e_commerce_client/presentation/blocs/checkout/checkout_bloc.dart';
import 'package:e_commerce_client/presentation/blocs/payment/payment_bloc.dart';
import 'package:e_commerce_client/presentation/blocs/product/product_bloc.dart';
import 'package:e_commerce_client/presentation/cubits/user/user_cubit.dart';
import 'package:e_commerce_client/presentation/cubits/wishlist/wishlist_cubit.dart';
import 'package:e_commerce_client/presentation/models/checkout_data.dart';
import 'package:e_commerce_client/presentation/screens/auth/login_screen.dart';
import 'package:e_commerce_client/presentation/screens/auth/sign_up_screen.dart';
import 'package:e_commerce_client/presentation/screens/address/pick_address_screen.dart';
import 'package:e_commerce_client/presentation/screens/cart/cart_screen.dart';
import 'package:e_commerce_client/presentation/screens/checkout/checkout_screen.dart';
import 'package:e_commerce_client/presentation/screens/home_screen.dart';
import 'package:e_commerce_client/presentation/screens/product/invalid_route_screen.dart';
import 'package:e_commerce_client/presentation/screens/product/product_details_screen.dart';
import 'package:e_commerce_client/presentation/screens/splash_screen.dart';
import 'package:e_commerce_client/service_locator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' hide State;
import 'package:go_router/go_router.dart';

import '../../../test/fixtures/product/product_fixtures.dart';
import '../auth/auth_test_app.dart';

class CheckoutFlowTestHarness {
  final _FakeMapRemoteData _mapRemoteData = _FakeMapRemoteData();
  final _FakeMapRepository _mapRepository = _FakeMapRepository();
  final _FakeAuthRepository _authRepository = _FakeAuthRepository();
  final _FakeCartRepository _cartRepository = _FakeCartRepository();
  final _FakeProductRepository _productRepository = _FakeProductRepository();
  final _FakeUserRepository _userRepository = _FakeUserRepository();
  final _FakeWishlistRepository _wishlistRepository = _FakeWishlistRepository();
  bool _isSetUp = false;

  late final AuthBloc authBloc = createAuthTestBloc(_authRepository);
  late final AddressPickerBloc addressBloc = AddressPickerBloc(
    mapRepository: _mapRepository,
    reverseGeocodeUseCase: ReverseGeocodeUseCase(_mapRepository),
  );
  late final CartBloc cartBloc = CartBloc(
    addToCart: AddToCart(_cartRepository),
    getCart: GetCart(_cartRepository),
    removeCartItem: RemoveCartItem(_cartRepository),
    clearCart: ClearCart(_cartRepository),
    updateCart: UpdateCart(_cartRepository),
  );
  late final ProductBloc productBloc = ProductBloc(
    getProducts: GetProducts(_productRepository),
    getProductById: GetProductById(_productRepository),
  );
  late final WishlistCubit wishlistCubit = WishlistCubit(
    addWishlist: AddWishlist(_wishlistRepository),
    getWishlist: GetWishlist(_wishlistRepository),
    removeWishlist: RemoveWishlist(_wishlistRepository),
    clearWishlist: ClearWishlist(_wishlistRepository),
  );
  late final CheckoutBloc checkoutBloc = CheckoutBloc();
  late final PaymentBloc paymentBloc = PaymentBloc();
  late final UserCubit userCubit = UserCubit(
    updateUserAddress: UpdateAddress(_userRepository),
    getUserLocation: GetUserLocation(_userRepository),
  );
  AddressEntity? get updatedAddress => _userRepository.updatedAddress;
  late final Widget app = CheckoutFlowTestApp(
    authBloc: authBloc,
    addressBloc: addressBloc,
    cartBloc: cartBloc,
    productBloc: productBloc,
    wishlistCubit: wishlistCubit,
    checkoutBloc: checkoutBloc,
    paymentBloc: paymentBloc,
    userCubit: userCubit,
  );

  Future<void> setUp() async {
    sl.allowReassignment = true;
    await sl.reset();
    sl.registerSingleton<MapRemoteData>(_mapRemoteData);
    _isSetUp = true;
  }

  Future<void> dispose() async {
    await Future.wait([
      authBloc.close(),
      addressBloc.close(),
      cartBloc.close(),
      productBloc.close(),
      wishlistCubit.close(),
      checkoutBloc.close(),
      paymentBloc.close(),
      userCubit.close(),
    ]);
    await _mapRemoteData.dispose();
    if (_isSetUp) await sl.reset();
  }
}

class CheckoutFlowTestApp extends StatefulWidget {
  const CheckoutFlowTestApp({
    required this.authBloc,
    required this.addressBloc,
    required this.cartBloc,
    required this.productBloc,
    required this.wishlistCubit,
    required this.checkoutBloc,
    required this.paymentBloc,
    required this.userCubit,
    super.key,
  });

  final AuthBloc authBloc;
  final AddressPickerBloc addressBloc;
  final CartBloc cartBloc;
  final ProductBloc productBloc;
  final WishlistCubit wishlistCubit;
  final CheckoutBloc checkoutBloc;
  final PaymentBloc paymentBloc;
  final UserCubit userCubit;

  @override
  State<CheckoutFlowTestApp> createState() => _CheckoutFlowTestAppState();
}

class _CheckoutFlowTestAppState extends State<CheckoutFlowTestApp> {
  late final GoRouter _router;
  bool _requestedUserLocation = false;

  @override
  void initState() {
    super.initState();
    _router = GoRouter(
      initialLocation: AppRouter.splash,
      routes: [
        GoRoute(
          path: AppRouter.splash,
          name: AppRouter.splashName,
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: AppRouter.login,
          name: AppRouter.loginName,
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: AppRouter.signUp,
          name: AppRouter.signUpName,
          builder: (context, state) => const SignUpScreen(),
        ),
        GoRoute(
          path: AppRouter.home,
          name: AppRouter.homeName,
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: AppRouter.productDetails,
          name: AppRouter.productDetailsName,
          builder: (context, state) {
            final productId = state.pathParameters['id'];
            if (productId == null) return const InvalidRouteScreen();

            widget.productBloc.loadProductById(productId);
            return ProductDetailScreen(productId: productId);
          },
        ),
        GoRoute(
          path: AppRouter.cart,
          name: AppRouter.cartName,
          builder: (context, state) => const CartScreen(),
        ),
        GoRoute(
          path: AppRouter.pickAddress,
          name: AppRouter.pickAddressName,
          builder: (context, state) {
            final checkoutData = state.extra;
            return AddressPickerScreen(
              checkoutData: checkoutData is CheckoutData ? checkoutData : null,
            );
          },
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

            if (!_requestedUserLocation) {
              _requestedUserLocation = true;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) widget.userCubit.getUserLocation();
              });
            }
            return CheckoutScreen(checkoutData: checkoutData);
          },
        ),
      ],
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.authBloc.add(const AuthCheckStatus());
    });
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
        BlocProvider.value(value: widget.authBloc),
        BlocProvider.value(value: widget.addressBloc),
        BlocProvider.value(value: widget.cartBloc),
        BlocProvider.value(value: widget.productBloc),
        BlocProvider.value(value: widget.wishlistCubit),
        BlocProvider.value(value: widget.checkoutBloc),
        BlocProvider.value(value: widget.paymentBloc),
        BlocProvider.value(value: widget.userCubit),
      ],
      child: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          final currentPath =
              _router.routerDelegate.currentConfiguration.uri.path;
          if (state is AuthUnauthenticated &&
              currentPath != AppRouter.login &&
              currentPath != AppRouter.signUp) {
            _router.goNamed(AppRouter.loginName);
          } else if (state is AuthAuthenticated &&
              (currentPath == AppRouter.splash ||
                  currentPath == AppRouter.login ||
                  currentPath == AppRouter.signUp)) {
            _router.goNamed(AppRouter.homeName);
          }
        },
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          routerConfig: _router,
        ),
      ),
    );
  }
}

class _FakeMapRemoteData implements MapRemoteData {
  final StreamController<MapCoordinateUpdate> _updates =
      StreamController<MapCoordinateUpdate>.broadcast();

  @override
  Stream<MapCoordinateUpdate> get coordinateUpdates => _updates.stream;

  @override
  Future<void> initializeMap(int mapViewId) async {}

  @override
  Future<void> moveCamera(
    int mapViewId,
    double latitude,
    double longitude,
    double zoom,
  ) async {}

  Future<void> dispose() => _updates.close();
}

class _FakeMapRepository implements MapRepository {
  static const _initialAddress = AddressEntity(
    latitude: 3.1579,
    longitude: 101.7115,
    formattedAddress: 'Kuala Lumpur City Centre, Malaysia',
    placeId: 'initial_place',
  );
  static const _selectedAddress = AddressEntity(
    latitude: 3.1400,
    longitude: 101.6900,
    formattedAddress: 'Bukit Bintang, Malaysia',
    placeId: 'resolved_place',
  );

  @override
  Future<Either<Failure, AddressEntity>> resolveInitialAddress() async =>
      right(_initialAddress);

  @override
  Future<Either<Failure, AddressEntity>> reverseGeocode({
    required double latitude,
    required double longitude,
    String fallbackPlaceId = 'unknown_place',
  }) async => right(_selectedAddress);

  @override
  Future<Either<Failure, Unit>> updateSelectedAddressOnMap({
    required int mapViewId,
    required AddressEntity address,
    bool moveCamera = true,
    double zoom = 16,
  }) async => right(unit);
}

class _FakeAuthRepository extends FakeAuthRepository {
  @override
  Future<Either<Failure, UserEntity>> getCurrentUser() async =>
      left(const Failure('Unauthorized'));

  @override
  Future<Either<Failure, UserEntity>> loginWithEmailPassword({
    required String email,
    required String password,
  }) async => right(
    UserEntity(
      userId: 'checkout-flow-user',
      firstName: 'Test',
      lastName: 'User',
      email: email,
      phone: '012-3456789',
      image: '',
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
  ];

  CartEntity _cart = const CartEntity(
    id: 'checkout-flow-cart',
    items: [],
    cartTotal: 0,
  );

  @override
  Future<Either<Failure, Unit>> addToCart({
    required String productId,
    required int quantity,
  }) async {
    final product = tProductSummaryEntityList.firstWhere(
      (item) => item.id == productId,
    );
    final existingItems = [..._cart.items];
    final existingIndex = existingItems.indexWhere(
      (item) => item.productId == productId,
    );

    if (existingIndex >= 0) {
      final item = existingItems[existingIndex];
      existingItems[existingIndex] = item.copyWith(
        quantity: item.quantity + quantity,
      );
    } else {
      existingItems.add(
        CartItemEntity(
          productId: product.id,
          name: product.name,
          price: product.finalPrice!.value,
          quantity: quantity,
          imageUrl: product.imageUrl,
          shippingOptions: _shippingOptions,
        ),
      );
    }

    _cart = _cart.copyWith(
      items: existingItems,
      cartTotal: existingItems.fold<double>(
        0,
        (total, item) => total + item.totalPrice,
      ),
    );
    return right(unit);
  }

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
        0,
        (total, item) => total + item.totalPrice,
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

class _FakeProductRepository implements ProductRepository {
  @override
  Future<Either<Failure, List<ProductSummaryEntity>>> getProducts(
    GetProductsParams params,
  ) async => right(tProductSummaryEntityList);

  @override
  Future<Either<Failure, ProductDetailsEntity>> getProductById(
    String productId,
  ) async {
    if (productId == tProductDetailsEntity.id) {
      return right(tProductDetailsEntity);
    }
    return left(const Failure('Product not found'));
  }
}

class _FakeUserRepository implements UserRepository {
  AddressEntity? updatedAddress;

  @override
  Future<Either<Failure, Unit>> updateUserAddress({
    required String address,
    required double latitude,
    required double longitude,
  }) async {
    updatedAddress = AddressEntity(
      latitude: latitude,
      longitude: longitude,
      formattedAddress: address,
      placeId: 'resolved_place',
    );
    return right(unit);
  }

  @override
  Future<Either<Failure, LocationEntity>> getUserLocation() async => right(
    const LocationEntity(
      address: 'Test address',
      latitude: 3.15,
      longitude: 101.7,
    ),
  );
}

class _FakeWishlistRepository implements WishlistRepository {
  @override
  Future<Either<Failure, Unit>> addWishlist(String productId) async =>
      right(unit);

  @override
  Future<Either<Failure, List<WishlistEntity>>> getWishlist() async =>
      right([]);

  @override
  Future<Either<Failure, Unit>> removeWishlist(String productId) async =>
      right(unit);

  @override
  Future<Either<Failure, Unit>> clearWishlist() async => right(unit);
}
