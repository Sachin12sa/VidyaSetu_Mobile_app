import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:local_auth/local_auth.dart';
import '../../core/api/api_client.dart';
import '../../core/models/user_model.dart';
import '../../core/storage/secure_storage.dart';
import '../../core/theme/vs_colors.dart';
import '../home/home_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key, required this.subdomain}) : super(key: key);
  final String subdomain;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _loginCtrl  = TextEditingController();
  final _passCtrl   = TextEditingController();
  final _localAuth  = LocalAuthentication();
  bool _showPass    = false;
  bool _loading     = false;
  bool _biometricAvailable = false;
  bool _biometricEnabled   = false;
  String? _error;

  String get _abbr => widget.subdomain.length >= 2
      ? widget.subdomain.substring(0, 2).toUpperCase()
      : widget.subdomain.toUpperCase();

  @override
  void initState() {
    super.initState();
    _checkBiometric();
  }

  Future<void> _checkBiometric() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;
      final isSupported = await _localAuth.isDeviceSupported();
      final enabled = await VSStorage.isBiometricEnabled();
      if (mounted) {
        setState(() {
          _biometricAvailable = canCheck && isSupported;
          _biometricEnabled   = enabled;
        });
        // Auto-trigger biometric if enabled and token exists
        if (_biometricEnabled && _biometricAvailable) {
          final token = await VSStorage.getToken();
          if (token != null && mounted) {
            _biometricLogin();
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _biometricLogin() async {
    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Use your fingerprint or Face ID to sign in to Shikshara',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );
      if (!authenticated || !mounted) return;

      // Biometric passed — use stored token to load user
      setState(() => _loading = true);
      final token = await VSStorage.getToken();
      final subdomain = await VSStorage.getSubdomain() ?? widget.subdomain;
      if (token == null) {
        setState(() { _error = 'No saved session. Please log in with your password.'; _loading = false; });
        return;
      }
      final client = ApiClient(subdomain);
      final res = await client.me();
      if (res['success'] == true || res['data'] != null) {
        final data = (res['data'] ?? res) as Map<String, dynamic>;
        final user = UserModel.fromJson(data);
        if (!mounted) return;
        Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => HomeShell(user: user, subdomain: subdomain),
        ));
      } else {
        // Token expired — clear it so user logs in normally
        await VSStorage.deleteToken();
        if (mounted) setState(() { _error = 'Session expired. Please log in again.'; _loading = false; });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _login() async {
    if (_loginCtrl.text.isEmpty || _passCtrl.text.isEmpty) return;
    setState(() { _loading = true; _error = null; });
    try {
      final client = ApiClient(widget.subdomain);
      final res = await client.login(
        login: _loginCtrl.text.trim(),
        password: _passCtrl.text,
      );
      if (res['success'] == true) {
        // API wraps payload in { success, message, data: { token, user } }
        final payload = res['data'] as Map<String, dynamic>;
        final token   = payload['token'] as String;
        final user    = UserModel.fromJson(payload['user'] as Map<String, dynamic>);
        await VSStorage.saveToken(token);
        await VSStorage.saveSubdomain(widget.subdomain);
        // Cache school name for header display
        final sn = (payload['user'] as Map<String, dynamic>?)?['school_name'] as String?;
        if (sn != null && sn.isNotEmpty) await VSStorage.saveSchoolName(sn);
        if (!mounted) return;
        // Offer biometric setup on first successful login
        if (_biometricAvailable && !_biometricEnabled) {
          _askEnableBiometric();
        }
        Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => HomeShell(
            user: user,
            subdomain: widget.subdomain,
          ),
        ));
      } else {
        setState(() { _error = res['message'] as String? ?? 'Login failed'; });
      }
    } on DioException catch (e) {
      String message;
      final code = e.response?.statusCode;
      final data = e.response?.data;
      String? serverMessage;
      if (data is Map<String, dynamic>) {
        final m = data['message'];
        if (m is String) serverMessage = m;
      }
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        message = 'Request timed out. Check your connection and try again.';
      } else if (e.type == DioExceptionType.connectionError ||
          e.error.toString().contains('SocketException') ||
          e.error.toString().contains('Connection refused')) {
        message = 'Cannot reach server. Is Herd running and on the same network?';
      } else if (code == 401 || code == 403) {
        message = serverMessage ?? 'Wrong credentials or account deactivated.';
      } else if (code != null && code >= 500) {
        message = serverMessage ??
            'Server error ($code). Check Laravel logs (storage/logs) or the login API route.';
      } else if (code == 422 && serverMessage != null) {
        message = serverMessage;
      } else if (serverMessage != null) {
        message = serverMessage;
      } else {
        message = 'Could not sign in (${code ?? e.type.name}).';
      }
      setState(() => _error = message);
    } on Exception catch (e) {
      final msg = e.toString();
      if (msg.contains('SocketException') || msg.contains('Connection refused')) {
        setState(() { _error = 'Cannot reach server. Is Herd running and on the same network?'; });
      } else if (msg.contains('401') || msg.contains('403')) {
        setState(() { _error = 'Wrong credentials or account deactivated.'; });
      } else {
        setState(() { _error = 'Connection error: $msg'; });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _askEnableBiometric() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          backgroundColor: VSColors.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Enable Fingerprint Login?', style: GoogleFonts.outfit(
            fontSize: 16, fontWeight: FontWeight.w700, color: VSColors.text,
          )),
          content: Text('Sign in next time with just your fingerprint or Face ID.',
            style: GoogleFonts.outfit(fontSize: 13, color: VSColors.sub)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Not now', style: GoogleFonts.outfit(color: VSColors.muted)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: VSColors.teal, elevation: 0),
              onPressed: () async {
                await VSStorage.setBiometricEnabled(true);
                if (mounted) Navigator.pop(context);
              },
              child: Text('Enable', style: GoogleFonts.outfit(
                color: Colors.black, fontWeight: FontWeight.w700,
              )),
            ),
          ],
        ),
      );
    });
  }

  @override
  void dispose() {
    _loginCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VSColors.bg,
      body: Stack(children: [
        // Aurora glow
        Positioned(
          top: 60, left: 0, right: 0,
          child: Center(
            child: Container(
              width: 260, height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  VSColors.teal.withValues(alpha: 0.08),
                  Colors.transparent,
                ]),
              ),
            ),
          ),
        ),
        SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(children: [
              const SizedBox(height: 50),

              // ── School badge ─────────────────────────────────
              Column(children: [
                Container(
                  width: 64, height: 64,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF0E5C4A), VSColors.teal],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: const [BoxShadow(
                      color: Color(0x4D00C8A8),
                      blurRadius: 32, offset: Offset(0, 8),
                    )],
                  ),
                  alignment: Alignment.center,
                  child: Text(_abbr, style: GoogleFonts.outfit(
                    fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white,
                  )),
                ),
                const SizedBox(height: 12),
                Text(widget.subdomain.toUpperCase(), style: GoogleFonts.outfit(
                  fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
                )),
                Text('Excellence in Education', style: GoogleFonts.outfit(
                  fontSize: 12, color: VSColors.sub,
                )),
              ]),
              const SizedBox(height: 32),

              // ── Form ─────────────────────────────────────────
              // Email / Username field
              _fieldLabel('Email or Username'),
              const SizedBox(height: 8),
              _inputField(
                controller: _loginCtrl,
                hint: 'admin@yoursaas.com',
                icon: Icons.email_outlined,
              ),
              const SizedBox(height: 16),
              _fieldLabel('Password'),
              const SizedBox(height: 8),
              _passwordField(),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Text('Forgot password?', style: GoogleFonts.outfit(
                  fontSize: 12, color: VSColors.teal, fontWeight: FontWeight.w600,
                )),
              ),
              const SizedBox(height: 16),

              // Error
              if (_error != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: VSColors.redBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: VSColors.red.withValues(alpha: 0.3)),
                  ),
                  child: Text(_error!, style: GoogleFonts.outfit(
                    fontSize: 12, color: VSColors.red,
                  )),
                ),
                const SizedBox(height: 12),
              ],

              // Sign in button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: VSColors.teal,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white,
                          ),
                        )
                      : Text('→ Sign In', style: GoogleFonts.outfit(
                          fontSize: 15, fontWeight: FontWeight.w700,
                          color: Colors.white,
                        )),
                ),
              ),
              const SizedBox(height: 16),

              // Biometric divider
              Row(children: [
                const Expanded(child: Divider(color: VSColors.border)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('or use', style: GoogleFonts.outfit(
                    fontSize: 11, color: VSColors.muted,
                  )),
                ),
                const Expanded(child: Divider(color: VSColors.border)),
              ]),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _biometricAvailable ? _biometricLogin : null,
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: _biometricAvailable ? VSColors.teal : VSColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: Icon(Icons.fingerprint,
                    color: _biometricAvailable ? VSColors.teal : VSColors.muted),
                  label: Text(
                    _biometricAvailable
                      ? (_biometricEnabled ? 'Sign in with Fingerprint / Face ID' : 'Face ID / Fingerprint')
                      : 'Biometric not available',
                    style: GoogleFonts.outfit(
                      fontSize: 14, fontWeight: FontWeight.w600,
                      color: _biometricAvailable ? VSColors.teal : VSColors.muted,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Text('← ${widget.subdomain}.yoursaas.test',
                style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted),
              ),
              const SizedBox(height: 24),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _fieldLabel(String text) => Align(
    alignment: Alignment.centerLeft,
    child: Text(text.toUpperCase(), style: GoogleFonts.outfit(
      fontSize: 11, fontWeight: FontWeight.w700,
      color: VSColors.sub, letterSpacing: 0.8,
    )),
  );

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
  }) => Container(
    decoration: BoxDecoration(
      color: VSColors.card,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: VSColors.border),
    ),
    child: Row(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Icon(icon, color: VSColors.muted, size: 16),
      ),
      Expanded(
        child: TextField(
          controller: controller,
          style: GoogleFonts.outfit(fontSize: 14, color: VSColors.text),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.outfit(color: VSColors.muted, fontSize: 14),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 13),
          ),
        ),
      ),
    ]),
  );

  Widget _passwordField() => Container(
    decoration: BoxDecoration(
      color: VSColors.card,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: VSColors.border),
    ),
    child: Row(children: [
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 14),
        child: Icon(Icons.lock_outline, color: VSColors.muted, size: 16),
      ),
      Expanded(
        child: TextField(
          controller: _passCtrl,
          obscureText: !_showPass,
          style: GoogleFonts.outfit(fontSize: 14, color: VSColors.text),
          decoration: InputDecoration(
            hintText: '••••••••',
            hintStyle: GoogleFonts.outfit(color: VSColors.muted, fontSize: 14),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 13),
          ),
        ),
      ),
      GestureDetector(
        onTap: () => setState(() => _showPass = !_showPass),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(_showPass ? 'Hide' : 'Show',
            style: GoogleFonts.outfit(fontSize: 12, color: VSColors.muted),
          ),
        ),
      ),
    ]),
  );
}
