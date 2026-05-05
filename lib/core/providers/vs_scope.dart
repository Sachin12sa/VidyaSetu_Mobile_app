import 'package:flutter/material.dart';
import '../api/api_client.dart';
import '../models/user_model.dart';

/// VSScope — InheritedWidget that makes [user], [subdomain], and [client]
/// available to any widget in the tree via [VSScope.of(context)].
///
/// Placed at the root of [HomeShell] so every screen — dashboards, feature
/// screens, detail pages — can call the API without prop-drilling.
///
/// Usage:
///   final scope = VSScope.of(context);
///   scope.client.attendance();
///   scope.user.name
///   scope.subdomain
class VSScope extends InheritedWidget {
  const VSScope({
    Key? key,
    required this.user,
    required this.subdomain,
    required this.client,
    required Widget child,
  }) : super(key: key, child: child);

  final UserModel user;
  final String subdomain;
  final ApiClient client;

  /// Returns the nearest [VSScope] ancestor. Throws if none found.
  static VSScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<VSScope>();
    assert(scope != null, 'VSScope not found in widget tree. Wrap HomeShell body with VSScope.');
    return scope!;
  }

  /// Returns null if no scope found (safe version for optional access).
  static VSScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<VSScope>();

  @override
  bool updateShouldNotify(VSScope old) =>
      user != old.user || subdomain != old.subdomain;
}
