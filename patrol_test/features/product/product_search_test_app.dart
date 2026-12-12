import 'package:e_commerce_client/core/errors/failure.dart';
import 'package:e_commerce_client/core/routes/app_router.dart';
import 'package:e_commerce_client/core/themes/app_theme.dart';
import 'package:e_commerce_client/domain/entity/product/product_details_entity.dart';
import 'package:e_commerce_client/domain/entity/product/product_summary_entity.dart';
import 'package:e_commerce_client/domain/entity/wishlist/wishlist_entity.dart';
import 'package:e_commerce_client/domain/repositories/product_repository.dart';
import 'package:e_commerce_client/domain/repositories/wishlist_repository.dart';
import 'package:e_commerce_client/domain/usecases/product/get_product_by_id.dart';
import 'package:e_commerce_client/domain/usecases/product/get_products.dart';
import 'package:e_commerce_client/domain/usecases/wishlist/add_wishlist.dart';
import 'package:e_commerce_client/domain/usecases/wishlist/clear_wishlist.dart';
import 'package:e_commerce_client/domain/usecases/wishlist/get_wishlist.dart';
import 'package:e_commerce_client/domain/usecases/wishlist/remove_wishlist.dart';
import 'package:e_commerce_client/presentation/blocs/product/product_bloc.dart';
import 'package:e_commerce_client/presentation/cubits/category/category_cubit.dart';
import 'package:e_commerce_client/presentation/cubits/wishlist/wishlist_cubit.dart';
import 'package:e_commerce_client/presentation/screens/product/invalid_route_screen.dart';
import 'package:e_commerce_client/presentation/screens/product/product_details_screen.dart';
import 'package:e_commerce_client/presentation/screens/product/product_search_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' hide State;
import 'package:go_router/go_router.dart';

import '../../../test/fixtures/product/product_fixtures.dart';

class ProductSearchTestHarness {
  final _FakeProductRepository _productRepository = _FakeProductRepository();
  final _FakeWishlistRepository _wishlistRepository = _FakeWishlistRepository();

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
  late final ProductSearchTestApp app = ProductSearchTestApp(
    productBloc: productBloc,
    wishlistCubit: wishlistCubit,
  );

  List<String?> get requestedProductCategories =>
      _productRepository.requestedCategories;

  Future<void> dispose() async {
    await Future.wait([productBloc.close(), wishlistCubit.close()]);
  }
}

class ProductSearchTestApp extends StatefulWidget {
  const ProductSearchTestApp({
    required this.productBloc,
    required this.wishlistCubit,
    super.key,
  });

  final ProductBloc productBloc;
  final WishlistCubit wishlistCubit;

  @override
  State<ProductSearchTestApp> createState() => _ProductSearchTestAppState();
}

class _ProductSearchTestAppState extends State<ProductSearchTestApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = GoRouter(
      initialLocation: AppRouter.productSearch,
      routes: [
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

class _FakeProductRepository implements ProductRepository {
  final List<String?> requestedCategories = [];

  @override
  Future<Either<Failure, List<ProductSummaryEntity>>> getProducts(
    GetProductsParams params,
  ) async {
    requestedCategories.add(params.category);
    return right(tProductSummaryEntityList);
  }

  @override
  Future<Either<Failure, ProductDetailsEntity>> getProductById(
    String productId,
  ) async => right(tProductDetailsEntity);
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
