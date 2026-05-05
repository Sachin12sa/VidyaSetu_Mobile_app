import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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
  final _loginCtrl = TextEditingController();
  final _passCtrl  = TextEditingController();
  bool _showPass  = false;
  bool _loading   = false;
  String? _error;

  String get _abbr => widget.subdomain.length >= 2
      ? widget.subdomain.substring(0, 2).toUpperCase()
      : widget.subdomain.toUpperCase();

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
        if (!mounted) return;
        Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => HomeShell(
            user: user,
            subdomain: widget.subdomain,
          ),
        ));
      } else {
        setState(() { _error = res['message'] as String? ?? 'Login failed'; });
      }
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
                  VSColors.teal.withOpacity(0.08),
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
                    border: Border.all(color: VSColors.red.withOpacity(0.3)),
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
                  onPressed: () {/* TODO: biometric via local_auth */},
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: VSColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.fingerprint, color: VSColors.sub),
                  label: Text('Face ID / Fingerprint', style: GoogleFonts.outfit(
                    fontSize: 14, fontWeight: FontWeight.w600, color: VSColors.sub,
                  )),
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
