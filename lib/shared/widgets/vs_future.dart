import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/vs_colors.dart';

/// Reusable FutureBuilder wrapper used by every API-connected screen.
///
/// Shows a shimmer-style skeleton while loading, a friendly error state
/// with retry, and calls [builder] when data arrives.
///
/// Usage:
///   VSFutureScreen<Map<String, dynamic>>(
///     future: () => VSScope.of(context).client.attendance(),
///     builder: (data) => AttendanceBody(data: data),
///   )
class VSFutureScreen<T> extends StatefulWidget {
  const VSFutureScreen({
    Key? key,
    required this.future,
    required this.builder,
    this.skeletonRows = 5,
  }) : super(key: key);

  /// Called (and re-called on retry) to produce the Future.
  final Future<T> Function() future;

  /// Called with the resolved data to build the success UI.
  final Widget Function(T data) builder;

  /// How many skeleton rows to show while loading.
  final int skeletonRows;

  @override
  State<VSFutureScreen<T>> createState() => _VSFutureScreenState<T>();
}

class _VSFutureScreenState<T> extends State<VSFutureScreen<T>> {
  late Future<T> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.future();
  }

  void _retry() => setState(() => _future = widget.future());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return _LoadingSkeleton(rows: widget.skeletonRows);
        }
        if (snap.hasError) {
          return _ErrorState(
            message: _friendlyError(snap.error),
            onRetry: _retry,
          );
        }
        if (!snap.hasData) {
          return _ErrorState(message: 'No data found.', onRetry: _retry);
        }
        return widget.builder(snap.data as T);
      },
    );
  }

  String _friendlyError(Object? error) {
    final s = error.toString();
    if (s.contains('401')) return 'Session expired. Please log in again.';
    if (s.contains('403')) return 'You don\'t have permission to view this.';
    if (s.contains('404')) return 'Data not found.';
    if (s.contains('500')) return 'Server error. Please try again later.';
    if (s.contains('SocketException') || s.contains('XMLHttpRequest')) {
      return 'Cannot reach server. Check your connection.';
    }
    return 'Something went wrong. Tap to retry.';
  }
}

// ── Loading skeleton ──────────────────────────────────────────────────────────
class _LoadingSkeleton extends StatefulWidget {
  const _LoadingSkeleton({required this.rows});
  final int rows;

  @override
  State<_LoadingSkeleton> createState() => _LoadingSkeletonState();
}

class _LoadingSkeletonState extends State<_LoadingSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _anim = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) {
        final opacity = 0.4 + _anim.value * 0.3;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header skeleton
              _bar(120, 16, opacity),
              const SizedBox(height: 20),
              // Row skeletons
              for (int i = 0; i < widget.rows; i++) ...[
                _card(opacity, i),
                const SizedBox(height: 10),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _bar(double w, double h, double opacity) => Container(
    width: w, height: h,
    decoration: BoxDecoration(
      color: VSColors.card.withValues(alpha: opacity),
      borderRadius: BorderRadius.circular(6),
    ),
  );

  Widget _card(double opacity, int i) => Container(
    height: 68,
    decoration: BoxDecoration(
      color: VSColors.card.withValues(alpha: opacity),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: VSColors.border),
    ),
    padding: const EdgeInsets.all(12),
    child: Row(children: [
      Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: VSColors.surface.withValues(alpha: opacity + 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 12,
              width: double.infinity,
              decoration: BoxDecoration(
                color: VSColors.surface.withValues(alpha: opacity + 0.1),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              height: 10,
              width: 120,
              decoration: BoxDecoration(
                color: VSColors.surface.withValues(alpha: opacity),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ],
        ),
      ),
    ]),
  );
}

// ── Error state ───────────────────────────────────────────────────────────────
class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56, height: 56,
              decoration: BoxDecoration(
                color: VSColors.redBg,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.wifi_off_rounded, color: VSColors.red, size: 26),
            ),
            const SizedBox(height: 14),
            Text(message, style: GoogleFonts.outfit(
              fontSize: 13, color: VSColors.sub, textStyle: const TextStyle(height: 1.5),
            ), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: Text('Try Again', style: GoogleFonts.outfit(
                fontSize: 13, fontWeight: FontWeight.w600,
              )),
              style: TextButton.styleFrom(foregroundColor: VSColors.teal),
            ),
          ],
        ),
      ),
    );
  }
}

/// Slim inline empty-state widget for screens with no data.
class VSEmptyState extends StatelessWidget {
  const VSEmptyState({
    Key? key,
    required this.icon,
    required this.title,
    this.subtitle,
  }) : super(key: key);

  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(
              color: VSColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: VSColors.border),
            ),
            child: Icon(icon, color: VSColors.muted, size: 24),
          ),
          const SizedBox(height: 12),
          Text(title, style: GoogleFonts.outfit(
            fontSize: 14, fontWeight: FontWeight.w600, color: VSColors.sub,
          )),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!, style: GoogleFonts.outfit(
              fontSize: 12, color: VSColors.muted,
            ), textAlign: TextAlign.center),
          ],
        ]),
      ),
    );
  }
}
