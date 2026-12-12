import 'package:e_commerce_client/core/errors/failure.dart' as errors;
import 'package:e_commerce_client/domain/entity/user_entity.dart';
import 'package:e_commerce_client/presentation/screens/auth/login_screen.dart';
import 'package:e_commerce_client/presentation/screens/home_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';
import 'package:fpdart/fpdart.dart';
import 'auth_test_app.dart';

void main() {
  patrolTest('Login → Enter email & password → Navigate to Home', ($) async {
    final authBloc = createAuthTestBloc(_FakeAuthRepository());
    addTearDown(authBloc.close);
    await $.pumpWidget(AuthTestApp(authBloc: authBloc));
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    expect($(LoginScreen), findsOneWidget);

    await $(#emailField).enterText('test@example.com');
    await $.pump();

    await $(#passwordField).enterText('password123');
    await $.pump();

    await $(#loginButton).tap();
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    expect($(HomeScreen), findsOneWidget);
  });

  patrolTest(
    'Login → Enter empty email & filled password → Show error message',
    ($) async {
      final authBloc = createAuthTestBloc(_FakeAuthRepository());
      addTearDown(authBloc.close);
      await $.pumpWidget(AuthTestApp(authBloc: authBloc));
      await $.pumpAndSettle(timeout: const Duration(seconds: 10));

      expect($(LoginScreen), findsOneWidget);

      await $(#emailField).enterText('');
      await $.pump();

      await $(#passwordField).enterText('password123');
      await $.pump();

      await $(#loginButton).tap();
      await $.pumpAndSettle();

      expect($('Please enter your email'), findsOneWidget);

      expect($(LoginScreen), findsOneWidget);
    },
  );

  patrolTest(
    'Login → Enter filled email & empty password → Show error message',
    ($) async {
      final authBloc = createAuthTestBloc(_FakeAuthRepository());
      addTearDown(authBloc.close);
      await $.pumpWidget(AuthTestApp(authBloc: authBloc));
      await $.pumpAndSettle(timeout: const Duration(seconds: 10));
      expect($(LoginScreen), findsOneWidget);

      await $(#emailField).enterText('test@example.com');
      await $.pump();

      await $(#passwordField).enterText('');
      await $.pump();

      await $(#loginButton).tap();
      await $('Please enter your password').waitUntilVisible();

      expect($('Please enter your password'), findsOneWidget);

      expect($(LoginScreen), findsOneWidget);
    },
  );

  patrolTest('Login → Enter invalid email → Show error message', ($) async {
    final authBloc = createAuthTestBloc(_FakeAuthRepository());
    addTearDown(authBloc.close);
    await $.pumpWidget(AuthTestApp(authBloc: authBloc));
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));
    expect($(LoginScreen), findsOneWidget);

    await $(#emailField).enterText('invalid-email');
    await $.pump();

    await $(#passwordField).enterText('password123');
    await $.pump();

    await $(#loginButton).tap();
    await $('Please enter a valid email').waitUntilVisible();

    expect($('Please enter a valid email'), findsOneWidget);

    expect($(LoginScreen), findsOneWidget);
  });

  patrolTest('Google Login → Navigate to Home', ($) async {
    final authBloc = createAuthTestBloc(_FakeAuthRepository());
    addTearDown(authBloc.close);
    await $.pumpWidget(AuthTestApp(authBloc: authBloc));
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));
    expect($(LoginScreen), findsOneWidget);

    await $(#googleLoginButton).tap();
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    expect($(HomeScreen), findsOneWidget);
  });

  patrolTest('Facebook Login → Navigate to Home', ($) async {
    final authBloc = createAuthTestBloc(_FakeAuthRepository());
    addTearDown(authBloc.close);
    await $.pumpWidget(AuthTestApp(authBloc: authBloc));
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));
    expect($(LoginScreen), findsOneWidget);

    await $(#facebookLoginButton).tap();
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    expect($(HomeScreen), findsOneWidget);
  });

  patrolTest('Login → Click on Sign Up Text → Navigate to Sign Up Screen', (
    $,
  ) async {
    final authBloc = createAuthTestBloc(_FakeAuthRepository());
    addTearDown(authBloc.close);
    await $.pumpWidget(AuthTestApp(authBloc: authBloc));
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));
    expect($(LoginScreen), findsOneWidget);

    await $(#signupText).tap();
    await $.pumpAndSettle(timeout: const Duration(seconds: 10));

    expect($('Sign Up'), findsOneWidget);
  });
}

class _FakeAuthRepository extends FakeAuthRepository {
  @override
  Future<Either<errors.Failure, UserEntity>> getCurrentUser() async =>
      left(const errors.Failure('Unauthorized'));

  @override
  Future<Either<errors.Failure, UserEntity>> loginWithEmailPassword({
    required String email,
    required String password,
  }) async => right(_user(email));

  @override
  Future<Either<errors.Failure, UserEntity>> loginWithGoogle() async =>
      right(_user('google.user@example.com'));

  @override
  Future<Either<errors.Failure, UserEntity>> loginWithFacebook() async =>
      right(_user('facebook.user@example.com'));

  UserEntity _user(String email) => UserEntity(
    userId: 'test-id',
    firstName: 'Test',
    lastName: 'User',
    email: email,
    phone: '012-3456789',
    image: '',
  );
}
