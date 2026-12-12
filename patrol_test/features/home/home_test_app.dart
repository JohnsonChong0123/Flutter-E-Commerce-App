import 'package:e_commerce_client/core/errors/failure.dart' as errors;
import 'package:e_commerce_client/core/routes/app_router.dart';
import 'package:e_commerce_client/core/themes/app_theme.dart';
import 'package:e_commerce_client/domain/entity/cart/cart_entity.dart';
import 'package:e_commerce_client/domain/entity/product/product_details_entity.dart';
import 'package:e_commerce_client/domain/entity/product/product_summary_entity.dart';
import 'package:e_commerce_client/domain/entity/user_entity.dart';
import 'package:e_commerce_client/domain/entity/wishlist/wishlist_entity.dart';
import 'package:e_commerce_client/domain/repositories/cart_repository.dart';
import 'package:e_commerce_client/domain/repositories/product_repository.dart';
import 'package:e_commerce_client/domain/repositories/wishlist_repository.dart';
import 'package:e_commerce_client/domain/usecases/cart/add_to_cart.dart';
import 'package:e_commerce_client/domain/usecases/cart/clear_cart.dart';
import 'package:e_commerce_client/domain/usecases/cart/get_cart.dart';
import 'package:e_commerce_client/domain/usecases/cart/remove_cart_item.dart';
import 'package:e_commerce_client/domain/usecases/cart/update_cart.dart';
import 'package:e_commerce_client/domain/usecases/product/get_product_by_id.dart';
import 'package:e_commerce_client/domain/usecases/product/get_products.dart';
import 'package:e_commerce_client/domain/usecases/wishlist/add_wishlist.dart';
import 'package:e_commerce_client/domain/usecases/wishlist/clear_wishlist.dart';
import 'package:e_commerce_client/domain/usecases/wishlist/get_wishlist.dart';
import 'package:e_commerce_client/domain/usecases/wishlist/remove_wishlist.dart';
import 'package:e_commerce_client/presentation/blocs/auth/auth_bloc.dart';
import 'package:e_commerce_client/presentation/blocs/cart/cart_bloc.dart';
import 'package:e_commerce_client/presentation/blocs/product/product_bloc.dart';
import 'package:e_commerce_client/presentation/cubits/category/category_cubit.dart';
import 'package:e_commerce_client/presentation/cubits/wishlist/wishlist_cubit.dart';
import 'package:e_commerce_client/presentation/screens/cart/cart_screen.dart';
import 'package:e_commerce_client/presentation/screens/home_screen.dart';
import 'package:e_commerce_client/presentation/screens/product/invalid_route_screen.dart';
import 'package:e_commerce_client/presentation/screens/product/product_details_screen.dart';
import 'package:e_commerce_client/presentation/screens/product/product_search_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' hide State;
import 'package:go_router/go_router.dart';
import '../../../test/fixtures/product/product_fixtures.dart';
import '../auth/auth_test_app.dart';

class HomeTestHarness {
  final _FakeAuthRepository _authRepository = _FakeAuthRepository();
  final _FakeCartRepository _cartRepository = _FakeCartRepository();
  final _FakeProductRepository _productRepository = _FakeProductRepository();
  final _FakeWishlistRepository _wishlistRepository = _FakeWishlistRepository();

  late final AuthBloc authBloc = createAuthTestBloc(_authRepository);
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

  late final HomeTestApp app = HomeTestApp(
    authBloc: authBloc,
    cartBloc: cartBloc,
    productBloc: productBloc,
    wishlistCubit: wishlistCubit,
  );

  List<String?> get requestedProductCategories =>
      _productRepository.requestedCategories;

  Future<void> dispose() async {
    await Future.wait([
      authBloc.close(),
      cartBloc.close(),
      productBloc.close(),
      wishlistCubit.close(),
    ]);
  }
}

class HomeTestApp extends StatefulWidget {
  const HomeTestApp({
    required this.authBloc,
    required this.cartBloc,
    required this.productBloc,
    required this.wishlistCubit,
    super.key,
  });

  final AuthBloc authBloc;
  final CartBloc cartBloc;
  final ProductBloc productBloc;
  final WishlistCubit wishlistCubit;

  @override
  State<HomeTestApp> createState() => _HomeTestAppState();
}

class _HomeTestAppState extends State<HomeTestApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = GoRouter(
      initialLocation: AppRouter.splash,
      routes: [
        GoRoute(
          path: AppRouter.splash,
          name: AppRouter.splashName,
          builder: (context, state) => const Scaffold(),
        ),
        GoRoute(
          path: AppRouter.home,
          name: AppRouter.homeName,
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: AppRouter.cart,
          name: AppRouter.cartName,
          builder: (context, state) => const CartScreen(),
        ),
        GoRoute(
          path: AppRouter.productSearch,
          name: AppRouter.productSearchName,
          builder: (context, state) => BlocProvider(
            create: (_) => CategoryCubit(),
            child: const ProductSearchScreen(),
          ),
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
        BlocProvider.value(value: widget.cartBloc),
        BlocProvider.value(value: widget.productBloc),
        BlocProvider.value(value: widget.wishlistCubit),
      ],
      child: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          final currentPath =
              _router.routerDelegate.currentConfiguration.uri.path;
          if (state is AuthAuthenticated && currentPath == AppRouter.splash) {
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

class _FakeAuthRepository extends FakeAuthRepository {
  @override
  Future<Either<errors.Failure, UserEntity>> getCurrentUser() async => right(
    const UserEntity(
      userId: 'test-id',
      firstName: 'Test',
      lastName: 'User',
      email: 'test@example.com',
      phone: '012-3456789',
      image: '',
    ),
  );
}

class _FakeCartRepository implements CartRepository {
  @override
  Future<Either<errors.Failure, Unit>> addToCart({
    required String productId,
    required int quantity,
  }) async => right(unit);

  @override
  Future<Either<errors.Failure, CartEntity>> getCart() async =>
      right(const CartEntity(id: 'test-cart', items: [], cartTotal: 0));

  @override
  Future<Either<errors.Failure, Unit>> removeCartItem(String productId) async =>
      right(unit);

  @override
  Future<Either<errors.Failure, Unit>> clearCart() async => right(unit);

  @override
  Future<Either<errors.Failure, Unit>> updateCart({
    required String productId,
    required int quantity,
  }) async => right(unit);
}

class _FakeProductRepository implements ProductRepository {
  final List<String?> requestedCategories = [];

  @override
  Future<Either<errors.Failure, List<ProductSummaryEntity>>> getProducts(
    GetProductsParams params,
  ) async {
    requestedCategories.add(params.category);
    return right(tProductSummaryEntityList);
  }

  @override
  Future<Either<errors.Failure, ProductDetailsEntity>> getProductById(
    String productId,
  ) async => right(tProductDetailsEntity);
}

class _FakeWishlistRepository implements WishlistRepository {
  @override
  Future<Either<errors.Failure, Unit>> addWishlist(String productId) async =>
      right(unit);

  @override
  Future<Either<errors.Failure, List<WishlistEntity>>> getWishlist() async =>
      right([]);

  @override
  Future<Either<errors.Failure, Unit>> removeWishlist(String productId) async =>
      right(unit);

  @override
  Future<Either<errors.Failure, Unit>> clearWishlist() async => right(unit);
}
