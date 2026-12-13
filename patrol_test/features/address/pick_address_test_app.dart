import 'dart:async';

import 'package:e_commerce_client/core/errors/failure.dart' as errors;
import 'package:e_commerce_client/core/routes/app_router.dart';
import 'package:e_commerce_client/core/themes/app_theme.dart';
import 'package:e_commerce_client/data/models/map/map_coord_update.dart';
import 'package:e_commerce_client/data/sources/remote/map_remote_data.dart';
import 'package:e_commerce_client/domain/entity/address/address_entity.dart';
import 'package:e_commerce_client/domain/entity/location_entity.dart';
import 'package:e_commerce_client/domain/repositories/map_repository.dart';
import 'package:e_commerce_client/domain/repositories/user_repository.dart';
import 'package:e_commerce_client/domain/usecases/address/reverse_geocode.dart';
import 'package:e_commerce_client/domain/usecases/user/get_user_location.dart';
import 'package:e_commerce_client/domain/usecases/user/update_address.dart';
import 'package:e_commerce_client/presentation/blocs/address/address_bloc.dart';
import 'package:e_commerce_client/presentation/blocs/checkout/checkout_bloc.dart';
import 'package:e_commerce_client/presentation/blocs/payment/payment_bloc.dart';
import 'package:e_commerce_client/presentation/cubits/user/user_cubit.dart';
import 'package:e_commerce_client/presentation/screens/address/pick_address_screen.dart';
import 'package:e_commerce_client/presentation/models/checkout_data.dart';
import 'package:e_commerce_client/presentation/screens/checkout/checkout_screen.dart';
import 'package:e_commerce_client/service_locator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart' hide State;
import 'package:go_router/go_router.dart';

class PickAddressTestHarness {
  final _FakeMapRemoteData _mapRemoteData = _FakeMapRemoteData();
  final _FakeMapRepository _mapRepository = _FakeMapRepository();
  final _FakeUserRepository _userRepository = _FakeUserRepository();

  late final AddressPickerBloc addressBloc = AddressPickerBloc(
    mapRepository: _mapRepository,
    reverseGeocodeUseCase: ReverseGeocodeUseCase(_mapRepository),
  );
  late final UserCubit userCubit = UserCubit(
    updateUserAddress: UpdateAddress(_userRepository),
    getUserLocation: GetUserLocation(_userRepository),
  );
  AddressEntity? get updatedAddress => _userRepository.updatedAddress;
  late final CheckoutBloc checkoutBloc = CheckoutBloc();
  late final PaymentBloc paymentBloc = PaymentBloc();
  late final Widget app = PickAddressTestApp(
    addressBloc: addressBloc,
    userCubit: userCubit,
    checkoutBloc: checkoutBloc,
    paymentBloc: paymentBloc,
  );

  Future<void> setUp() async {
    sl.allowReassignment = true;
    await sl.reset();
    sl.registerSingleton<MapRemoteData>(_mapRemoteData);
  }

  Future<void> dispose() async {
    await Future.wait([
      addressBloc.close(),
      userCubit.close(),
      checkoutBloc.close(),
      paymentBloc.close(),
    ]);
    await _mapRemoteData.dispose();
    await sl.reset();
  }
}

class PickAddressTestApp extends StatefulWidget {
  const PickAddressTestApp({
    required this.addressBloc,
    required this.userCubit,
    required this.checkoutBloc,
    required this.paymentBloc,
    super.key,
  });

  final AddressPickerBloc addressBloc;
  final UserCubit userCubit;
  final CheckoutBloc checkoutBloc;
  final PaymentBloc paymentBloc;

  static const _checkoutData = CheckoutData(
    subtotal: 100,
    shipping: 5,
    total: 105,
  );

  @override
  State<PickAddressTestApp> createState() => _PickAddressTestAppState();
}

class _PickAddressTestAppState extends State<PickAddressTestApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = GoRouter(
      initialLocation: AppRouter.pickAddress,
      routes: [
        GoRoute(
          path: AppRouter.pickAddress,
          name: AppRouter.pickAddressName,
          builder: (context, state) => MultiBlocProvider(
            providers: [
              BlocProvider.value(value: widget.addressBloc),
              BlocProvider.value(value: widget.userCubit),
            ],
            child: const AddressPickerScreen(
              checkoutData: PickAddressTestApp._checkoutData,
            ),
          ),
        ),
        GoRoute(
          path: AppRouter.checkout,
          name: AppRouter.checkoutName,
          builder: (context, state) {
            final checkoutData = state.extra;
            return MultiBlocProvider(
              providers: [
                BlocProvider.value(value: widget.checkoutBloc),
                BlocProvider.value(value: widget.paymentBloc),
                BlocProvider.value(value: widget.userCubit),
              ],
              child: CheckoutScreen(
                checkoutData: checkoutData is CheckoutData
                    ? checkoutData
                    : PickAddressTestApp._checkoutData,
              ),
            );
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
    return MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: _router,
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

  static const _resolvedAddress = AddressEntity(
    latitude: 3.1400,
    longitude: 101.6900,
    formattedAddress: 'Bukit Bintang, Malaysia',
    placeId: 'resolved_place',
  );

  @override
  Future<Either<errors.Failure, AddressEntity>> resolveInitialAddress() async =>
      right(_initialAddress);

  @override
  Future<Either<errors.Failure, AddressEntity>> reverseGeocode({
    required double latitude,
    required double longitude,
    String fallbackPlaceId = 'unknown_place',
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    return right(_resolvedAddress);
  }

  @override
  Future<Either<errors.Failure, Unit>> updateSelectedAddressOnMap({
    required int mapViewId,
    required AddressEntity address,
    bool moveCamera = true,
    double zoom = 16,
  }) async => right(unit);
}

class _FakeUserRepository implements UserRepository {
  AddressEntity? updatedAddress;

  @override
  Future<Either<errors.Failure, Unit>> updateUserAddress({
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
  Future<Either<errors.Failure, LocationEntity>> getUserLocation() async =>
      right(
        const LocationEntity(
          latitude: 3.1579,
          longitude: 101.7115,
          address: 'Kuala Lumpur City Centre, Malaysia',
        ),
      );
}
