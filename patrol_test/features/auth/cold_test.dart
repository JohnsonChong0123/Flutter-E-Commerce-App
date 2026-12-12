import 'package:e_commerce_client/core/errors/failure.dart' as errors;
import 'package:e_commerce_client/domain/entity/user_entity.dart';
import 'package:e_commerce_client/presentation/screens/auth/login_screen.dart';
import 'package:e_commerce_client/presentation/screens/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:fpdart/fpdart.dart';
import 'auth_test_app.dart';

void main() {
  patrolTest('Cold start → No token → Navigate to Login', ($) async {
    final authBloc = createAuthTestBloc(_FakeAuthRepository());
    addTearDown(authBloc.close);
    await $.pumpWidget(AuthTestApp(authBloc: authBloc));
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    expect($(LoginScreen), findsOneWidget);
  });

  patrolTest('Cold start → With token → Navigate to Home', ($) async {
    final authBloc = createAuthTestBloc(
      _FakeAuthRepository(authenticated: true),
    );
    addTearDown(authBloc.close);
    await $.pumpWidget(AuthTestApp(authBloc: authBloc));
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    expect($(HomeScreen), findsOneWidget);
  });
}

class _FakeAuthRepository extends FakeAuthRepository {
  _FakeAuthRepository({this.authenticated = false});

  final bool authenticated;

  @override
  Future<Either<errors.Failure, UserEntity>> getCurrentUser() async {
    if (!authenticated) return left(const errors.Failure('Unauthorized'));
    return right(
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
}
