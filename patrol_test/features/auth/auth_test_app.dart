import 'package:e_commerce_client/core/errors/failure.dart';
import 'package:e_commerce_client/core/routes/app_router.dart';
import 'package:e_commerce_client/core/themes/app_theme.dart';
import 'package:e_commerce_client/domain/entity/product/product_details_entity.dart';
import 'package:e_commerce_client/domain/entity/product/product_summary_entity.dart';
import 'package:e_commerce_client/domain/entity/user_entity.dart';
import 'package:e_commerce_client/domain/entity/wishlist/wishlist_entity.dart';
import 'package:e_commerce_client/domain/repositories/auth_repository.dart';
import 'package:e_commerce_client/domain/repositories/product_repository.dart';
import 'package:e_commerce_client/domain/repositories/wishlist_repository.dart';
import 'package:e_commerce_client/domain/usecases/auth/check_auth_status.dart';
import 'package:e_commerce_client/domain/usecases/auth/facebook_login.dart';
import 'package:e_commerce_client/domain/usecases/auth/google_login.dart';
import 'package:e_commerce_client/domain/usecases/auth/login.dart';
import 'package:e_commerce_client/domain/usecases/auth/logout.dart';
import 'package:e_commerce_client/domain/usecases/auth/sign_up.dart';
import 'package:e_commerce_client/domain/usecases/product/get_product_by_id.dart';
import 'package:e_commerce_client/domain/usecases/product/get_products.dart';
import 'package:e_commerce_client/domain/usecases/wishlist/add_wishlist.dart';
import 'package:e_commerce_client/domain/usecases/wishlist/clear_wishlist.dart';
import 'package:e_commerce_client/domain/usecases/wishlist/get_wishlist.dart';
import 'package:e_commerce_client/domain/usecases/wishlist/remove_wishlist.dart';
import 'package:e_commerce_client/presentation/blocs/auth/auth_bloc.dart';
import 'package:e_commerce_client/presentation/blocs/product/product_bloc.dart';
import 'package:e_commerce_client/presentation/cubits/wishlist/wishlist_cubit.dart';
import 'package:e_commerce_client/presentation/screens/auth/login_screen.dart';
import 'package:e_commerce_client/presentation/screens/auth/sign_up_screen.dart';
import 'package:e_commerce_client/presentation/screens/home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' hide State;
import 'package:go_router/go_router.dart';

AuthBloc createAuthTestBloc(AuthRepository repository) => AuthBloc(
  signUp: SignUp(repository),
  login: Login(repository),
  googleLogin: GoogleLogin(repository),
  facebookLogin: FacebookLogin(repository),
  checkAuthStatus: CheckAuthStatus(repository),
  logout: Logout(repository),
);

abstract class FakeAuthRepository implements AuthRepository {
  @override
  Future<Either<Failure, Unit>> signUpWithEmailPassword({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String phone,
  }) async => throw UnimplementedError();

  @override
  Future<Either<Failure, UserEntity>> loginWithEmailPassword({
    required String email,
    required String password,
  }) async => throw UnimplementedError();

  @override
  Future<Either<Failure, UserEntity>> loginWithGoogle() async =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, UserEntity>> loginWithFacebook() async =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, UserEntity>> getCurrentUser() async =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, Unit>> logout() async => throw UnimplementedError();
}

class AuthTestApp extends StatefulWidget {
  const AuthTestApp({required this.authBloc, super.key});

  final AuthBloc authBloc;

  @override
  State<AuthTestApp> createState() => _AuthTestAppState();
}

class _AuthTestAppState extends State<AuthTestApp> {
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
        BlocProvider(
          create: (_) => ProductBloc(
            getProducts: GetProducts(_FakeProductRepository()),
            getProductById: GetProductById(_FakeProductRepository()),
          ),
        ),
        BlocProvider(
          create: (_) => WishlistCubit(
            addWishlist: AddWishlist(_FakeWishlistRepository()),
            getWishlist: GetWishlist(_FakeWishlistRepository()),
            removeWishlist: RemoveWishlist(_FakeWishlistRepository()),
            clearWishlist: ClearWishlist(_FakeWishlistRepository()),
          ),
        ),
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

class _FakeProductRepository implements ProductRepository {
  @override
  Future<Either<Failure, List<ProductSummaryEntity>>> getProducts(
    GetProductsParams params,
  ) async => right([]);

  @override
  Future<Either<Failure, ProductDetailsEntity>> getProductById(
    String productId,
  ) async => left(const Failure('Product not found'));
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
