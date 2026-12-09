import 'package:flutter/material.dart';

/// Holds the single [GlobalKey<NavigatorState>] for the root [MaterialApp].
/// Used only by the auth [BlocListener] in [MyApp] for state-driven navigation.
/// All other navigation uses [Navigator.of(context)] directly.
class AppNavigator {
  AppNavigator._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  /// App-wide [RouteObserver] used for [RouteAware] subscriptions.
  /// Widgets can subscribe to know when they become active after a pop.
  static final RouteObserver<ModalRoute<void>> routeObserver =
      RouteObserver<ModalRoute<void>>();

  /// Optional route to resume immediately after a guest signs in or signs up.
  static String? pendingRoute;
  static Object? pendingArguments;

  static void setPendingRoute(String route, [Object? arguments]) {
    pendingRoute = route;
    pendingArguments = arguments;
  }

  static void clearPendingRoute() {
    pendingRoute = null;
    pendingArguments = null;
  }
}
