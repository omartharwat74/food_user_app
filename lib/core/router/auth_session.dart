import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'package:food_user_app/core/router/route_names.dart';
import 'package:food_user_app/features/auth/presentation/bloc/auth_state.dart';

/// Where to send the user after they log in.
class ReturnTarget {
  const ReturnTarget(this.location, {this.extra});

  final String location;
  final Object? extra;
}

/// Router-level view of the login session (L10).
///
/// [AuthBloc] emits many transient states during login (OTP sent, verifying,
/// ...), so this keeps a sticky "is logged in" flag that only changes on
/// [Authenticated], [Unauthenticated], [AuthGuest] and [LogoutInProgress].
///
/// It notifies the router only on logout. Logging in never triggers a
/// redirect by itself: the login screens decide between onboarding and home
/// after loading addresses, then call [goAfterLogin].
class AuthSession extends ChangeNotifier {
  AuthSession({Stream<AuthState>? states, AuthState? initialState}) {
    if (initialState != null) _apply(initialState);
    _subscription = states?.listen(_apply);
  }

  static const _returnToParam = 'returnTo';

  StreamSubscription<AuthState>? _subscription;
  bool _resolved = false;
  bool _authenticated = false;
  ReturnTarget? _returnTarget;

  bool get isResolved => _resolved;
  bool get isAuthenticated => _authenticated;
  ReturnTarget? get pendingReturnTarget => _returnTarget;

  void _apply(AuthState state) {
    if (state is Authenticated) {
      _resolved = true;
      _authenticated = true;
    } else if (state is Unauthenticated ||
        state is AuthGuest ||
        state is LogoutInProgress) {
      final wasAuthenticated = _authenticated;
      _resolved = true;
      _authenticated = false;
      if (wasAuthenticated) {
        _returnTarget = null;
        notifyListeners();
      }
    }
  }

  /// Remembers where to go after login. Only in-app paths are accepted.
  void rememberReturn(String location, {Object? extra}) {
    if (!isSafeReturnLocation(location)) return;
    _returnTarget = ReturnTarget(location, extra: extra);
  }

  /// Picks up `returnTo` from the login page URL, without dropping an
  /// `extra` already stored for the same location (guest gate).
  void rememberReturnFromLoginUri(Uri uri) {
    final returnTo = returnToFrom(uri);
    if (returnTo == null || _returnTarget?.location == returnTo) return;
    rememberReturn(returnTo);
  }

  ReturnTarget? takeReturnTarget() {
    final target = _returnTarget;
    _returnTarget = null;
    return target;
  }

  /// Paths that need a logged-in user.
  static bool isProtected(String path) {
    // `/cart/product-details` is the product sheet guests browse; only the
    // cart itself is protected.
    if (path == RouteNames.cart) return true;
    if (path == RouteNames.orderHistory) return true;
    if (path == RouteNames.settings) return true;
    if (path == RouteNames.notifications) return true;
    return path.startsWith('${RouteNames.checkout}/') ||
        path == RouteNames.checkout ||
        path.startsWith('/order/') ||
        path == RouteNames.profile ||
        path.startsWith('${RouteNames.profile}/');
  }

  static bool isAuthPath(String path) =>
      path == RouteNames.authEntry ||
      path.startsWith('${RouteNames.authEntry}/');

  static bool isSafeReturnLocation(String location) {
    if (!location.startsWith('/') || location.startsWith('//')) return false;
    final path = Uri.tryParse(location)?.path ?? '';
    return path.isNotEmpty &&
        path != RouteNames.splash &&
        !isAuthPath(path);
  }

  static String loginLocation({String? returnTo}) {
    if (returnTo == null || !isSafeReturnLocation(returnTo)) {
      return RouteNames.authEntry;
    }
    return Uri(
      path: RouteNames.authEntry,
      queryParameters: {_returnToParam: returnTo},
    ).toString();
  }

  /// `returnTo` from an `/auth?returnTo=` location, if safe.
  static String? returnToFrom(Uri uri) {
    final value = uri.queryParameters[_returnToParam];
    return (value != null && isSafeReturnLocation(value)) ? value : null;
  }

  /// GoRouter `redirect`. Pure: it reads state and never changes it.
  String? redirect(Uri uri) {
    if (!_resolved) return null; // The splash is still deciding.
    final path = uri.path;
    if (!_authenticated && isProtected(path)) {
      return loginLocation(returnTo: uri.toString());
    }
    if (_authenticated && isAuthPath(path)) {
      return RouteNames.home;
    }
    return null;
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

/// Ends a successful login: goes home, then opens the page the user was
/// sent to login from, if any (L10 step 4, D-2).
void goAfterLogin(BuildContext context, AuthSession session) {
  final target = session.takeReturnTarget();
  final router = GoRouter.of(context);
  router.go(RouteNames.home);
  if (target == null) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    router.push(target.location, extra: target.extra);
  });
}
