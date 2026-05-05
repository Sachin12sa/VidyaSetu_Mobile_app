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

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Force dark status bar
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  // Portrait only
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const VidyaSetuApp());
}

class VidyaSetuApp extends StatelessWidget {
  const VidyaSetuApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VidyaSetu',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const _SplashGate(),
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
    // Wait for splash animation
    await Future.delayed(const Duration(milliseconds: 1600));

    final token = await VSStorage.getToken();
    final subdomain = await VSStorage.getSubdomain();

    if (!mounted) return;

    if (token == null || subdomain == null) {
      _navigate(const SchoolSelectorScreen());
      return;
    }

    // Try to validate token
    try {
      final client = ApiClient(subdomain);
      final data = await client.me();
      final user = UserModel.fromJson(data['data'] ?? data);
      if (!mounted) return;
      _navigate(HomeShell(user: user, subdomain: subdomain));
    } catch (e) {
      // Token invalid — clear and go to login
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
            // Logo mark
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF00D4B4), Color(0xFF0891B2)],
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: VSColors.teal.withOpacity(0.4),
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Center(
                child: Text('VS', style: GoogleFonts.outfit(
                  fontSize: 30, fontWeight: FontWeight.w900, color: Colors.black,
                )),
              ),
            ),
            const SizedBox(height: 20),
            Text('VidyaSetu', style: GoogleFonts.outfit(
              fontSize: 28, fontWeight: FontWeight.w900, color: VSColors.text,
              letterSpacing: -0.5,
            )),
            const SizedBox(height: 4),
            Text('Bridge of Education', style: GoogleFonts.outfit(
              fontSize: 13, color: VSColors.sub, letterSpacing: 0.5,
            )),
            const SizedBox(height: 40),
            SizedBox(
              width: 24, height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation(VSColors.teal.withOpacity(0.6)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
