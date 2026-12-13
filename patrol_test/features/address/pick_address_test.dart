import 'dart:async';
import 'dart:io';

import 'package:e_commerce_client/data/models/map/map_coord_update.dart';
import 'package:e_commerce_client/data/models/location_model.dart';
import 'package:e_commerce_client/data/repositories/map_repository_impl.dart';
import 'package:e_commerce_client/data/sources/remote/geocoding_remote_data.dart';
import 'package:e_commerce_client/data/sources/remote/map_remote_data.dart';
import 'package:e_commerce_client/data/sources/remote/user_remote_data.dart';
import 'package:e_commerce_client/domain/entity/address/address_entity.dart';
import 'package:e_commerce_client/domain/entity/location_entity.dart';
import 'package:e_commerce_client/domain/repositories/user_repository.dart';
import 'package:e_commerce_client/domain/usecases/address/reverse_geocode.dart';
import 'package:e_commerce_client/domain/usecases/user/get_user_location.dart';
import 'package:e_commerce_client/domain/usecases/user/update_address.dart';
import 'package:e_commerce_client/core/errors/failure.dart' as errors;
import 'package:e_commerce_client/presentation/blocs/address/address_bloc.dart';
import 'package:e_commerce_client/presentation/cubits/user/user_cubit.dart';
import 'package:e_commerce_client/presentation/screens/address/pick_address_screen.dart';
import 'package:e_commerce_client/service_locator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:geolocator/geolocator.dart';
import 'package:patrol/patrol.dart';
import 'pick_address_test_app.dart';

void main() {
  patrolTest('Location permission denied → Use saved address fallback', (
    $,
  ) async {
    final mapRemoteData = _FakeMapRemoteData();
    final userRemoteData = _FakeUserRemoteData();
    final mapRepository = MapRepositoryImpl(
      mapRemoteData: mapRemoteData,
      geocodingRemoteData: Platform.isIOS
          ? _DeniedGeocodingRemoteData()
          : GeocodingRemoteDataImpl(),
      userRemoteData: userRemoteData,
    );
    final addressBloc = AddressPickerBloc(
      mapRepository: mapRepository,
      reverseGeocodeUseCase: ReverseGeocodeUseCase(mapRepository),
    );
    final userCubit = UserCubit(
      updateUserAddress: UpdateAddress(_FakeUserRepository()),
      getUserLocation: GetUserLocation(_FakeUserRepository()),
    );

    sl.allowReassignment = true;
    await sl.reset();
    sl.registerSingleton<MapRemoteData>(mapRemoteData);
    addTearDown(() {
      addressBloc.close();
      userCubit.close();
      mapRemoteData.dispose();
      sl.reset();
    });

    await $.pumpWidget(
      MaterialApp(
        home: MultiBlocProvider(
          providers: [
            BlocProvider.value(value: addressBloc),
            BlocProvider.value(value: userCubit),
          ],
          child: const AddressPickerScreen(),
        ),
      ),
    );
    await $.pump(const Duration(seconds: 1));

    addressBloc.add(const MapViewCreated(mapViewId: 7));
    await $.pump();
    await Future<void>.delayed(const Duration(seconds: 1));

    if (!Platform.isIOS) {
      expect(await $.platform.mobile.isPermissionDialogVisible(), isTrue);
      await $.platform.mobile.denyPermission();
      await $.pump(const Duration(seconds: 1));
    }
    await $(
      'Saved test address',
    ).waitUntilVisible(timeout: const Duration(seconds: 10));

    expect($('Lat: 3.150000, Lng: 101.700000'), findsOneWidget);
    await Future<void>.delayed(const Duration(seconds: 2));
  });

  patrolTest('Pick address → Resolve location → Confirm address', ($) async {
    final harness = PickAddressTestHarness();
    await harness.setUp();
    addTearDown(harness.dispose);
    await $.pumpWidget(harness.app);
    await $.pump(const Duration(seconds: 1));

    expect($(AddressPickerScreen), findsOneWidget);
    expect($('Select Address'), findsOneWidget);
    expect($(ElevatedButton), findsOneWidget);

    if (!Platform.isAndroid) {
      harness.addressBloc.add(const MapViewCreated(mapViewId: 7));
    }

    await $(
      'Kuala Lumpur City Centre, Malaysia',
    ).waitUntilVisible(timeout: const Duration(seconds: 10));
    expect($('Lat: 3.157900, Lng: 101.711500'), findsOneWidget);
    expect($('Confirm Address'), findsOneWidget);

    harness.addressBloc.add(
      const MapCoordinateUpdated(latitude: 3.140000, longitude: 101.690000),
    );
    await $(
      'Bukit Bintang, Malaysia',
    ).waitUntilVisible(timeout: const Duration(seconds: 10));

    await $('Confirm Address').tap(settlePolicy: SettlePolicy.noSettle);
    await $('Checkout').waitUntilVisible(timeout: const Duration(seconds: 10));

    expect(
      harness.updatedAddress,
      const AddressEntity(
        latitude: 3.140000,
        longitude: 101.690000,
        formattedAddress: 'Bukit Bintang, Malaysia',
        placeId: 'resolved_place',
      ),
    );
    expect($('Checkout'), findsOneWidget);
    await Future<void>.delayed(const Duration(seconds: 2));
  });
}

class _FakeMapRemoteData implements MapRemoteData {
  final StreamController<MapCoordinateUpdate> _updates =
      StreamController<MapCoordinateUpdate>.broadcast();

  @override
  Stream<MapCoordinateUpdate> get coordinateUpdates => _updates.stream;

  void emitCoordinateUpdate(MapCoordinateUpdate update) {
    _updates.add(update);
  }

  @override
  Future<void> initializeMap(int mapViewId) async {}

  @override
  Future<void> moveCamera(
    int mapViewId,
    double latitude,
    double longitude,
    double zoom,
  ) async {}

  void dispose() {
    _updates.close();
  }
}

class _FakeUserRemoteData implements UserRemoteData {
  @override
  Future<void> updateUserAddress({
    required String address,
    required double latitude,
    required double longitude,
  }) async {}

  @override
  Future<LocationModel> getUserLocation() async => const LocationModel(
    latitude: 3.15,
    longitude: 101.70,
    address: 'Saved test address',
  );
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

class _DeniedGeocodingRemoteData extends GeocodingRemoteDataImpl {
  @override
  Future<LocationPermission> checkAndRequestPermission() async =>
      LocationPermission.denied;
}
