import 'package:e_commerce_client/core/errors/failure.dart';
import 'package:e_commerce_client/core/routes/app_router.dart';
import 'package:e_commerce_client/core/themes/app_theme.dart';
import 'package:e_commerce_client/domain/entity/cart/cart_entity.dart';
import 'package:e_commerce_client/domain/entity/product/product_details_entity.dart';
import 'package:e_commerce_client/domain/entity/product/product_summary_entity.dart';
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
import 'package:e_commerce_client/presentation/blocs/cart/cart_bloc.dart';
import 'package:e_commerce_client/presentation/blocs/product/product_bloc.dart';
import 'package:e_commerce_client/presentation/cubits/wishlist/wishlist_cubit.dart';
import 'package:e_commerce_client/presentation/screens/cart/cart_screen.dart';
import 'package:e_commerce_client/presentation/screens/product/invalid_route_screen.dart';
import 'package:e_commerce_client/presentation/screens/product/product_details_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' hide State;
import 'package:go_router/go_router.dart';

import '../../../test/fixtures/product/product_fixtures.dart';

class ProductDetailsTestHarness {
  final _FakeCartRepository _cartRepository = _FakeCartRepository();
  final _FakeProductRepository _productRepository = _FakeProductRepository();
  final _FakeWishlistRepository _wishlistRepository = _FakeWishlistRepository();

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
  late final ProductDetailsTestApp app = ProductDetailsTestApp(
    cartBloc: cartBloc,
    productBloc: productBloc,
    wishlistCubit: wishlistCubit,
  );

  String? get lastAddedProductId => _cartRepository.lastAddedProductId;
  int? get lastAddedQuantity => _cartRepository.lastAddedQuantity;

  Future<void> dispose() async {
    await Future.wait([
      cartBloc.close(),
      productBloc.close(),
      wishlistCubit.close(),
    ]);
  }
}

class ProductDetailsTestApp extends StatefulWidget {
  const ProductDetailsTestApp({
    required this.cartBloc,
    required this.productBloc,
    required this.wishlistCubit,
    super.key,
  });

  final CartBloc cartBloc;
  final ProductBloc productBloc;
  final WishlistCubit wishlistCubit;

  @override
  State<ProductDetailsTestApp> createState() => _ProductDetailsTestAppState();
}

class _ProductDetailsTestAppState extends State<ProductDetailsTestApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = GoRouter(
      initialLocation: AppRouter.productDetails.replaceFirst(':id', 'test'),
      routes: [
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
        BlocProvider.value(value: widget.productBloc),
        BlocProvider.value(value: widget.wishlistCubit),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: _router,
      ),
    );
  }
}

class _FakeCartRepository implements CartRepository {
  String? lastAddedProductId;
  int? lastAddedQuantity;

  @override
  Future<Either<Failure, Unit>> addToCart({
    required String productId,
    required int quantity,
  }) async {
    lastAddedProductId = productId;
    lastAddedQuantity = quantity;
    return right(unit);
  }

  @override
  Future<Either<Failure, CartEntity>> getCart() async =>
      right(const CartEntity(id: 'test-cart', items: [], cartTotal: 0));

  @override
  Future<Either<Failure, Unit>> removeCartItem(String productId) async =>
      right(unit);

  @override
  Future<Either<Failure, Unit>> clearCart() async => right(unit);

  @override
  Future<Either<Failure, Unit>> updateCart({
    required String productId,
    required int quantity,
  }) async => right(unit);
}

class _FakeProductRepository implements ProductRepository {
  @override
  Future<Either<Failure, List<ProductSummaryEntity>>> getProducts(
    GetProductsParams params,
  ) async => right(tProductSummaryEntityList);

  @override
  Future<Either<Failure, ProductDetailsEntity>> getProductById(
    String productId,
  ) async => right(tProductDetailsEntity);
}

class _FakeWishlistRepository implements WishlistRepository {
  final Map<String, WishlistEntity> _items = {};

  @override
  Future<Either<Failure, Unit>> addWishlist(String productId) async {
    _items[productId] = WishlistEntity(
      productId: productId,
      name: tProductDetailsEntity.name,
      imageUrl: tProductDetailsEntity.imageUrl,
      finalPrice: tProductDetailsEntity.finalPrice!.value,
    );
    return right(unit);
  }

  @override
  Future<Either<Failure, List<WishlistEntity>>> getWishlist() async =>
      right(_items.values.toList());

  @override
  Future<Either<Failure, Unit>> removeWishlist(String productId) async {
    _items.remove(productId);
    return right(unit);
  }

  @override
  Future<Either<Failure, Unit>> clearWishlist() async {
    _items.clear();
    return right(unit);
  }
}
