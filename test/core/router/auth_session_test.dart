import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_app/core/router/auth_session.dart';
import 'package:food_user_app/features/auth/domain/entities/user.dart';
import 'package:food_user_app/features/auth/presentation/bloc/auth_state.dart';

void main() {
  late StreamController<AuthState> states;
  late AuthSession session;

  Future<void> emit(AuthState state) async {
    states.add(state);
    await Future<void>.delayed(Duration.zero);
  }

  setUp(() {
    states = StreamController<AuthState>.broadcast();
    session = AuthSession(states: states.stream);
  });

  tearDown(() async {
    session.dispose();
    await states.close();
  });

  test('does not redirect before the auth check resolves', () {
    expect(session.redirect(Uri.parse('/cart')), isNull);
  });

  test('guest on a protected route goes to login with returnTo', () async {
    await emit(const AuthGuest());
    final target = session.redirect(Uri.parse('/order/12'));
    expect(target, isNotNull);
    final uri = Uri.parse(target!);
    expect(uri.path, '/auth');
    expect(uri.queryParameters['returnTo'], '/order/12');
  });

  test('public routes stay open for guests', () async {
    await emit(const Unauthenticated());
    for (final path in [
      '/home',
      '/search',
      '/restaurant/3',
      '/cart/product-details?store_id=3',
      '/market-details/5',
      '/help',
    ]) {
      expect(session.redirect(Uri.parse(path)), isNull, reason: path);
    }
  });

  test('protected routes', () {
    for (final path in [
      '/cart',
      '/checkout',
      '/checkout/address',
      '/orders',
      '/order/7',
      '/profile',
      '/profile/addresses',
      '/settings',
    ]) {
      expect(AuthSession.isProtected(path), isTrue, reason: path);
    }
    expect(AuthSession.isProtected('/cart/product-details'), isFalse);
  });

  test('logged-in user opening /auth goes home', () async {
    await emit(Authenticated(_user));
    expect(session.redirect(Uri.parse('/auth/phone')), '/home');
    expect(session.redirect(Uri.parse('/cart')), isNull);
  });

  test('transient login states keep the logged-in flag', () async {
    await emit(Authenticated(_user));
    await emit(const PhoneOtpSendInProgress());
    expect(session.isAuthenticated, isTrue);
  });

  test('notifies the router only on logout and clears the return target',
      () async {
    var notified = 0;
    session.addListener(() => notified++);

    await emit(Authenticated(_user));
    expect(notified, 0);

    session.rememberReturn('/cart');
    await emit(const LogoutInProgress());
    expect(notified, 1);
    expect(session.pendingReturnTarget, isNull);
  });

  test('keeps the extra stored by the guest gate for the same location', () {
    final extra = Object();
    session.rememberReturn('/cart/product-details', extra: extra);
    session.rememberReturnFromLoginUri(
      Uri.parse(AuthSession.loginLocation(returnTo: '/cart/product-details')),
    );
    expect(session.takeReturnTarget()?.extra, same(extra));
    expect(session.takeReturnTarget(), isNull);
  });

  test('rejects unsafe return locations', () {
    expect(AuthSession.isSafeReturnLocation('https://evil.example'), isFalse);
    expect(AuthSession.isSafeReturnLocation('//evil.example'), isFalse);
    expect(AuthSession.isSafeReturnLocation('/auth/phone'), isFalse);
    expect(AuthSession.isSafeReturnLocation('/order/5'), isTrue);
    expect(AuthSession.loginLocation(returnTo: '//x'), '/auth');
  });
}

const _user = User(id: '1', name: 'Test', phone: '01000000000');
