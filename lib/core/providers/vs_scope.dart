import 'package:flutter/material.dart';
import '../api/api_client.dart';
import '../models/user_model.dart';
import '../../shared/widgets/vs_page_scaffold.dart';

/// VSScope — InheritedWidget that makes [user], [subdomain], [client],
/// [features], and [capabilities] available to any widget in the tree.
///
/// Placed at the root of [HomeShell] so every screen can call the API,
/// read user data, and gate UI elements behind plan/capability checks
/// without prop-drilling.
///
/// Usage:
///   final scope = VSScope.of(context);
///   scope.client.attendance();
///   scope.user.name
///   scope.hasFeature('library')       // plan-level gate
///   scope.can('can_view_leave')       // user-level capability gate
class VSScope extends InheritedWidget {
  const VSScope({
    Key? key,
    required this.user,
    required this.subdomain,
    required this.client,
    required Widget child,
    this.features = const {},
    this.capabilities = const {},
    this.onTabSwitch,
  }) : super(key: key, child: child);

  final UserModel user;
  final String subdomain;
  final ApiClient client;

  /// Plan-level feature flags from /api/v1/features
  /// e.g. { 'library': true, 'hostel': false }
  final Map<String, dynamic> features;

  /// User-level capability flags from /api/v1/features
  /// e.g. { 'can_view_leave': true, 'can_approve_leave': false }
  final Map<String, dynamic> capabilities;

  /// Callback provided by [HomeShell] to switch the active bottom tab.
  /// Call via [VSScope.switchTab] — does nothing when accessed from a
  /// pushed route (where HomeShell is not in the tree).
  final void Function(String tabId)? onTabSwitch;

  /// Returns the nearest [VSScope] ancestor. Throws if none found.
  static VSScope of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<VSScope>();
    assert(scope != null, 'VSScope not found in widget tree. Wrap HomeShell body with VSScope.');
    return scope!;
  }

  /// Returns null if no scope found (safe version for optional access).
  static VSScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<VSScope>();

  /// Whether the tenant's plan includes [feature].
  /// Defaults to true when features haven't loaded yet (don't block UI).
  bool hasFeature(String feature) =>
      features.isEmpty ? true : (features[feature] as bool? ?? true);

  /// Whether the current user has [capability].
  /// e.g. scope.can('can_view_leave')
  bool can(String capability) =>
      capabilities.isEmpty ? true : (capabilities[capability] as bool? ?? false);

  /// Switch to a bottom tab in [HomeShell] by tab ID (e.g. 'fees', 'homework').
  ///
  /// Calls the [onTabSwitch] callback supplied by HomeShell. Safe to call from
  /// pushed routes — it silently does nothing when not inside HomeShell.
  ///
  /// Usage:
  ///   VSScope.switchTab(context, 'fees');
  static void switchTab(BuildContext context, String tabId) {
    VSScope.of(context).onTabSwitch?.call(tabId);
  }

  /// Push a full-screen route wrapping [child] in [VSPageScaffold].
  ///
  /// Use this for content-only widgets (FeesScreen, AttendanceScreen, etc.)
  /// that do not have their own Scaffold. The scaffold shows a consistent
  /// header with back-arrow and [title].
  ///
  /// Usage:
  ///   VSScope.pushPage(context, 'Attendance', AttendanceScreen(role: 'student'));
  static Future<T?> pushPage<T>(
    BuildContext context,
    String title,
    Widget child, {
    bool scrollable = true,
    List<Widget> trailing = const [],
  }) {
    final scope = VSScope.of(context);
    return Navigator.push<T>(
      context,
      MaterialPageRoute(
        builder: (_) => VSScope(
          user:         scope.user,
          subdomain:    scope.subdomain,
          client:       scope.client,
          features:     scope.features,
          capabilities: scope.capabilities,
          child: VSPageScaffold(
            title: title,
            scrollable: scrollable,
            trailing: trailing,
            child: child,
          ),
        ),
      ),
    );
  }

  /// Push a full-screen route while preserving the current VSScope.
  ///
  /// Use this for screens that manage their own [Scaffold]
  /// (e.g. [NoticeDetailScreen], [ChatThreadScreen]).
  /// For content-only widgets, prefer [pushPage] to avoid overflow/layout bugs.
  ///
  /// Usage:
  ///   VSScope.push(context, NoticeDetailScreen(noticeId: id));
  static Future<T?> push<T>(BuildContext context, Widget child) {
    final scope = VSScope.of(context);
    return Navigator.push<T>(
      context,
      MaterialPageRoute(
        builder: (_) => VSScope(
          user:         scope.user,
          subdomain:    scope.subdomain,
          client:       scope.client,
          features:     scope.features,
          capabilities: scope.capabilities,
          child:        child,
        ),
      ),
    );
  }

  @override
  bool updateShouldNotify(VSScope old) =>
      user != old.user ||
      subdomain != old.subdomain ||
      features != old.features ||
      capabilities != old.capabilities;
  // Note: onTabSwitch is intentionally excluded — it's a stable callback
  // set once by HomeShell and never changes, so we don't need to rebuild.
}
