import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/storage/secure_storage.dart' show VSStorage;
import 'core/api/api_client.dart';
import 'core/models/user_model.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/vs_colors.dart';
import 'features/auth/school_selector_screen.dart';
import 'features/home/home_shell.dart';
import 'features/notifications/notifications_screen.dart';

// ── Global navigator key (used by FcmService for notification-tap routing) ──
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

// ── Global theme notifier (used by SettingsScreen to switch theme at runtime) ─
final ValueNotifier<ThemeMode> appThemeMode = ValueNotifier(ThemeMode.dark);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase — must be initialised before using any Firebase service.
  // NOTE: this requires google-services.json (Android) and
  //       GoogleService-Info.plist (iOS) to be present in the native project.
  //       For local dev without those files the call is a no-op on the Dart
  //       side; push notifications simply won't arrive until the config files
  //       are added.
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // Firebase config files not present — continue without push notifications
  }

  // Load saved theme before first frame
  final savedTheme = await VSStorage.getThemeMode();
  appThemeMode.value = switch (savedTheme) {
    'light'  => ThemeMode.light,
    'dark'   => ThemeMode.dark,
    _        => ThemeMode.system,
  };

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const ShiksharaApp());
}

class ShiksharaApp extends StatelessWidget {
  const ShiksharaApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appThemeMode,
      builder: (_, mode, __) => MaterialApp(
        title: 'Shikshara',
        debugShowCheckedModeBanner: false,
        navigatorKey: appNavigatorKey,
        theme:      AppTheme.light,
        darkTheme:  AppTheme.dark,
        themeMode:  mode,
        home: const _SplashGate(),
        // Named routes used by FcmService for notification-tap navigation.
        // These push a standalone screen on top of whatever is currently shown.
        routes: {
          '/notifications': (_) => const NotificationsScreen(),
        },
      ),
    );
  }
}

/// Checks secure storage to decide whether to show splash→home or login
class _SplashGate extends StatefulWidget {
  const _SplashGate();

  @override
  State<_SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<_SplashGate> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _ctrl.forward();
    _checkAuth();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _checkAuth() async {
    await Future.delayed(const Duration(milliseconds: 1600));

    final token     = await VSStorage.getToken();
    final subdomain = await VSStorage.getSubdomain();

    if (!mounted) return;

    if (token == null || subdomain == null) {
      _navigate(const SchoolSelectorScreen());
      return;
    }

    try {
      final client = ApiClient(subdomain);
      final data   = await client.me();
      final user   = UserModel.fromJson(data['data'] ?? data);
      if (!mounted) return;
      _navigate(HomeShell(user: user, subdomain: subdomain));
    } catch (e) {
      await VSStorage.clearAll();
      if (!mounted) return;
      _navigate(const SchoolSelectorScreen());
    }
  }

  void _navigate(Widget screen) {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => screen,
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 400),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VSColors.bg,
      body: FadeTransition(
        opacity: _fade,
        child: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // App logo mark
            Container(
              width: 84, height: 84,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF00D4B4), Color(0xFF0891B2)],
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: VSColors.teal.withValues(alpha: 0.4),
                    blurRadius: 28,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Center(
                child: Text('S', style: GoogleFonts.outfit(
                  fontSize: 38, fontWeight: FontWeight.w900, color: Colors.white,
                )),
              ),
            ),
            const SizedBox(height: 20),
            Text('Shikshara', style: GoogleFonts.outfit(
              fontSize: 30, fontWeight: FontWeight.w900, color: VSColors.text,
              letterSpacing: -0.5,
            )),
            const SizedBox(height: 4),
            Text('Run Your School, The Smart Way', style: GoogleFonts.outfit(
              fontSize: 12, color: VSColors.sub, letterSpacing: 0.3,
            )),
            const SizedBox(height: 44),
            SizedBox(
              width: 22, height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation(VSColors.teal.withValues(alpha: 0.6)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
