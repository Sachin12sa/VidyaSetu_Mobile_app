import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({Key? key}) : super(key: key);

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _currentCtrl = TextEditingController();
  final _newCtrl     = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _showCurrent = false;
  bool _showNew     = false;
  bool _showConfirm = false;
  bool _loading     = false;
  String? _error;
  String? _success;

  double get _strength {
    final p = _newCtrl.text;
    if (p.isEmpty) return 0;
    double s = 0;
    if (p.length >= 8) s += 0.25;
    if (p.length >= 12) s += 0.15;
    if (RegExp(r'[A-Z]').hasMatch(p)) s += 0.2;
    if (RegExp(r'[0-9]').hasMatch(p)) s += 0.2;
    if (RegExp(r'[!@#\$%^&*(),.?":{}|<>]').hasMatch(p)) s += 0.2;
    return s.clamp(0.0, 1.0);
  }

  Color get _strengthColor {
    final s = _strength;
    if (s < 0.4) return VSColors.red;
    if (s < 0.7) return VSColors.orange;
    return VSColors.green;
  }

  String get _strengthLabel {
    final s = _strength;
    if (s == 0)   return '';
    if (s < 0.4)  return 'Weak';
    if (s < 0.7)  return 'Fair';
    if (s < 0.9)  return 'Strong';
    return 'Very strong';
  }

  Future<void> _submit() async {
    if (_currentCtrl.text.isEmpty || _newCtrl.text.isEmpty || _confirmCtrl.text.isEmpty) {
      setState(() { _error = 'All fields are required.'; });
      return;
    }
    if (_newCtrl.text != _confirmCtrl.text) {
      setState(() { _error = 'New passwords do not match.'; });
      return;
    }
    if (_strength < 0.4) {
      setState(() { _error = 'Password too weak. Add uppercase, numbers, or symbols.'; });
      return;
    }

    setState(() { _loading = true; _error = null; _success = null; });

    try {
      final client = VSScope.of(context).client;
      await client.changePassword(
        currentPassword: _currentCtrl.text,
        newPassword: _newCtrl.text,
        newPasswordConfirmation: _confirmCtrl.text,
      );
      if (!mounted) return;
      setState(() { _success = 'Password changed successfully.'; });
      _currentCtrl.clear();
      _newCtrl.clear();
      _confirmCtrl.clear();
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('422') || msg.contains('incorrect')) {
        setState(() { _error = 'Current password is incorrect.'; });
      } else {
        setState(() { _error = 'Failed to change password. Try again.'; });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VSColors.bg,
      appBar: AppBar(
        backgroundColor: VSColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: VSColors.text),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Change Password', style: GoogleFonts.outfit(
          fontSize: 16, fontWeight: FontWeight.w700, color: VSColors.text,
        )),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 8),

          // Icon header
          Center(
            child: Container(
              width: 60, height: 60,
              decoration: BoxDecoration(
                color: VSColors.tealBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: VSColors.teal.withValues(alpha: 0.3)),
              ),
              child: const Icon(Icons.lock_outline_rounded, color: VSColors.teal, size: 28),
            ),
          ),
          const SizedBox(height: 20),

          _label('CURRENT PASSWORD'),
          const SizedBox(height: 8),
          _passwordField(
            controller: _currentCtrl,
            hint: 'Your current password',
            show: _showCurrent,
            onToggle: () => setState(() => _showCurrent = !_showCurrent),
          ),
          const SizedBox(height: 16),

          _label('NEW PASSWORD'),
          const SizedBox(height: 8),
          _passwordField(
            controller: _newCtrl,
            hint: 'Min. 8 characters',
            show: _showNew,
            onToggle: () => setState(() => _showNew = !_showNew),
            onChanged: (_) => setState(() {}),
          ),

          // Strength bar
          if (_newCtrl.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: _strength,
                    backgroundColor: VSColors.surface,
                    valueColor: AlwaysStoppedAnimation(_strengthColor),
                    minHeight: 5,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(_strengthLabel, style: GoogleFonts.outfit(
                fontSize: 11, color: _strengthColor, fontWeight: FontWeight.w600,
              )),
            ]),
          ],
          const SizedBox(height: 16),

          _label('CONFIRM NEW PASSWORD'),
          const SizedBox(height: 8),
          _passwordField(
            controller: _confirmCtrl,
            hint: 'Re-enter new password',
            show: _showConfirm,
            onToggle: () => setState(() => _showConfirm = !_showConfirm),
          ),
          const SizedBox(height: 20),

          // Error
          if (_error != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: VSColors.redBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: VSColors.red.withValues(alpha: 0.3)),
              ),
              child: Text(_error!, style: GoogleFonts.outfit(fontSize: 12, color: VSColors.red)),
            ),

          // Success
          if (_success != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: VSColors.greenBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: VSColors.green.withValues(alpha: 0.3)),
              ),
              child: Row(children: [
                const Icon(Icons.check_circle_outline, color: VSColors.green, size: 16),
                const SizedBox(width: 8),
                Text(_success!, style: GoogleFonts.outfit(fontSize: 12, color: VSColors.green)),
              ]),
            ),

          const SizedBox(height: 16),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _loading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: VSColors.teal,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                elevation: 0,
              ),
              child: _loading
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                  : Text('Update Password', style: GoogleFonts.outfit(
                      fontSize: 14, fontWeight: FontWeight.w700)),
            ),
          ),

          const SizedBox(height: 32),
        ]),
      ),
    );
  }

  Widget _label(String t) => Text(t, style: GoogleFonts.outfit(
    fontSize: 10, fontWeight: FontWeight.w700,
    color: VSColors.sub, letterSpacing: 0.8,
  ));

  Widget _passwordField({
    required TextEditingController controller,
    required String hint,
    required bool show,
    required VoidCallback onToggle,
    ValueChanged<String>? onChanged,
  }) => Container(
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
          controller: controller,
          obscureText: !show,
          onChanged: onChanged,
          style: GoogleFonts.outfit(fontSize: 14, color: VSColors.text),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.outfit(color: VSColors.muted, fontSize: 13),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 13),
          ),
        ),
      ),
      GestureDetector(
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(show ? 'Hide' : 'Show',
            style: GoogleFonts.outfit(fontSize: 12, color: VSColors.muted)),
        ),
      ),
    ]),
  );
}
