import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:local_auth/local_auth.dart';
import '../../core/models/user_model.dart';
import '../../core/providers/vs_scope.dart';
import '../../../main.dart' show appThemeMode;
import '../../core/storage/secure_storage.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_section_label.dart';
import '../auth/school_selector_screen.dart';
import '../auth/change_password_screen.dart';
import '../notifications/notifications_screen.dart';
import '../profile/profile_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key, required this.user}) : super(key: key);
  final UserModel user;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _auth = LocalAuthentication();

  // Biometric
  bool _biometricAvailable = false;
  bool _biometricEnabled   = false;

  // Theme
  String _themeMode = 'system';

  // Notification preferences (local)
  bool _notifAnnouncements = true;
  bool _notifExams         = true;
  bool _notifFees          = true;
  bool _notifLeave         = true;
  bool _notifAttendance    = false;

  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final canCheck    = await _auth.canCheckBiometrics;
    final isSupported = await _auth.isDeviceSupported();
    final enabled     = await VSStorage.isBiometricEnabled();
    final theme       = await VSStorage.getThemeMode();

    // Load notification prefs
    final notifPrefs = await VSStorage.getNotifPrefs();

    if (mounted) setState(() {
      _biometricAvailable = canCheck && isSupported;
      _biometricEnabled   = enabled;
      _themeMode          = theme;
      _notifAnnouncements = notifPrefs['announcements'] ?? true;
      _notifExams         = notifPrefs['exams']         ?? true;
      _notifFees          = notifPrefs['fees']          ?? true;
      _notifLeave         = notifPrefs['leave']         ?? true;
      _notifAttendance    = notifPrefs['attendance']    ?? false;
      _loading            = false;
    });
  }

  Future<void> _toggleBiometric(bool value) async {
    if (!_biometricAvailable) {
      _showInfo('Biometric Not Available',
        'Your device does not support fingerprint or face unlock, or no biometrics are enrolled in device settings.');
      return;
    }
    if (value) {
      try {
        final ok = await _auth.authenticate(
          localizedReason: 'Verify your identity to enable biometric login',
          options: const AuthenticationOptions(stickyAuth: true),
        );
        if (!ok) return;
      } catch (_) { return; }
    }
    await VSStorage.setBiometricEnabled(value);
    if (mounted) setState(() => _biometricEnabled = value);
  }

  Future<void> _saveNotifPref(String key, bool value) async {
    await VSStorage.setNotifPref(key, value);
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: VSColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Sign Out', style: GoogleFonts.outfit(
          fontSize: 16, fontWeight: FontWeight.w700, color: VSColors.text,
        )),
        content: Text('You will need to enter your password again.',
          style: GoogleFonts.outfit(fontSize: 13, color: VSColors.sub)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.outfit(color: VSColors.muted))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: VSColors.red, elevation: 0),
            onPressed: () => Navigator.pop(context, true),
            child: Text('Sign Out', style: GoogleFonts.outfit(
              color: Colors.white, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await VSStorage.clearAll();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const SchoolSelectorScreen()),
        (_) => false,
      );
    }
  }

  void _showInfo(String title, String body) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: VSColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: GoogleFonts.outfit(
          fontSize: 15, fontWeight: FontWeight.w700, color: VSColors.text)),
        content: Text(body, style: GoogleFonts.outfit(fontSize: 13, color: VSColors.sub)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK', style: GoogleFonts.outfit(color: VSColors.teal)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: VSColors.teal));
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const VSSectionLabel(label: 'Settings'),

        // ── Profile card ──────────────────────────────────────────────
        GestureDetector(
          onTap: () => VSScope.pushPage(context, 'My Profile', ProfileScreen(user: widget.user)),
          child: VSCard(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                width: 52, height: 52,
                decoration: BoxDecoration(
                  color: widget.user.accentColor.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(widget.user.initials, style: GoogleFonts.outfit(
                  fontSize: 20, fontWeight: FontWeight.w800, color: widget.user.accentColor,
                )),
              ),
              const SizedBox(width: 14),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.user.name, style: GoogleFonts.outfit(
                  fontSize: 15, fontWeight: FontWeight.w700, color: VSColors.text,
                )),
                Text(widget.user.email ?? widget.user.username ?? '',
                  style: GoogleFonts.outfit(fontSize: 12, color: VSColors.sub)),
              ])),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: widget.user.accentColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(widget.user.roleLabel, style: GoogleFonts.outfit(
                  fontSize: 11, fontWeight: FontWeight.w700, color: widget.user.accentColor,
                )),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right, color: VSColors.muted, size: 18),
            ]),
          ),
        ),
        const SizedBox(height: 20),

        // ── Notifications ─────────────────────────────────────────────
        const VSSectionLabel(label: 'Notifications'),
        VSCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(children: [
            _navTile(
              icon: Icons.notifications_outlined,
              iconColor: VSColors.blue,
              title: 'View All Notifications',
              onTap: () => VSScope.pushPage(context, 'Notifications', const NotificationsScreen()),
            ),
            _divider(),
            _switchTile(
              icon: Icons.campaign_outlined,
              iconColor: VSColors.blue,
              title: 'Announcements',
              subtitle: 'General school notices',
              value: _notifAnnouncements,
              onChanged: (v) {
                setState(() => _notifAnnouncements = v);
                _saveNotifPref('announcements', v);
              },
            ),
            _switchTile(
              icon: Icons.quiz_outlined,
              iconColor: VSColors.orange,
              title: 'Exams & Results',
              subtitle: 'Exam schedules and result alerts',
              value: _notifExams,
              onChanged: (v) {
                setState(() => _notifExams = v);
                _saveNotifPref('exams', v);
              },
            ),
            _switchTile(
              icon: Icons.receipt_outlined,
              iconColor: VSColors.teal,
              title: 'Fee Reminders',
              subtitle: 'Upcoming and overdue fee alerts',
              value: _notifFees,
              onChanged: (v) {
                setState(() => _notifFees = v);
                _saveNotifPref('fees', v);
              },
            ),
            _switchTile(
              icon: Icons.event_busy_outlined,
              iconColor: VSColors.green,
              title: 'Leave Updates',
              subtitle: 'Leave approval / rejection alerts',
              value: _notifLeave,
              onChanged: (v) {
                setState(() => _notifLeave = v);
                _saveNotifPref('leave', v);
              },
            ),
            _switchTile(
              icon: Icons.checklist_outlined,
              iconColor: VSColors.sub,
              title: 'Attendance Alerts',
              subtitle: 'Daily attendance status',
              value: _notifAttendance,
              onChanged: (v) {
                setState(() => _notifAttendance = v);
                _saveNotifPref('attendance', v);
              },
            ),
          ]),
        ),
        const SizedBox(height: 20),

        // ── Security ──────────────────────────────────────────────────
        const VSSectionLabel(label: 'Security'),
        VSCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(children: [
            // Biometric — always visible; disabled with info when unavailable
            _biometricTile(),
            _divider(),
            _navTile(
              icon: Icons.lock_outline,
              iconColor: VSColors.blue,
              title: 'Change Password',
              onTap: () => VSScope.push(context, const ChangePasswordScreen()),
            ),
          ]),
        ),
        const SizedBox(height: 20),

        // ── Appearance ────────────────────────────────────────────────
        const VSSectionLabel(label: 'Appearance'),
        VSCard(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Theme', style: GoogleFonts.outfit(
              fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
            )),
            const SizedBox(height: 10),
            Row(children: [
              _themeChip('Light',  'light',  Icons.light_mode_outlined),
              const SizedBox(width: 8),
              _themeChip('Dark',   'dark',   Icons.dark_mode_outlined),
              const SizedBox(width: 8),
              _themeChip('System', 'system', Icons.brightness_auto_outlined),
            ]),
          ]),
        ),
        const SizedBox(height: 20),

        // ── About ─────────────────────────────────────────────────────
        const VSSectionLabel(label: 'About'),
        VSCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(children: [
            _infoTile(icon: Icons.school_outlined,    title: 'School',     value: widget.user.name),
            _divider(),
            _infoTile(icon: Icons.badge_outlined,     title: 'Role',       value: widget.user.roleLabel),
            _divider(),
            _infoTile(icon: Icons.info_outline,       title: 'App Version', value: '1.0.0'),
            _divider(),
            _navTile(
              icon: Icons.help_outline,
              iconColor: VSColors.muted,
              title: 'Help & Support',
              onTap: () => _showInfo('Help & Support',
                'For assistance, contact your school administrator or email support@vidyasetu.com'),
            ),
          ]),
        ),
        const SizedBox(height: 28),

        // ── Sign out ──────────────────────────────────────────────────
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: _logout,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: VSColors.red),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.logout, color: VSColors.red, size: 18),
            label: Text('Sign Out', style: GoogleFonts.outfit(
              fontSize: 14, fontWeight: FontWeight.w700, color: VSColors.red,
            )),
          ),
        ),
      ]),
    );
  }

  // ── Biometric tile — always visible ───────────────────────────────
  Widget _biometricTile() {
    final available  = _biometricAvailable;
    final iconColor  = available ? VSColors.teal : VSColors.muted;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(children: [
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(Icons.fingerprint, color: iconColor, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Fingerprint / Face ID', style: GoogleFonts.outfit(
            fontSize: 13, fontWeight: FontWeight.w600,
            color: available ? VSColors.text : VSColors.muted,
          )),
          Text(
            available
                ? 'Sign in without typing your password'
                : 'Not available on this device',
            style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted),
          ),
        ])),
        if (!available)
          GestureDetector(
            onTap: () => _showInfo('Biometric Unavailable',
              'Fingerprint or Face ID is not set up on this device. '
              'Go to device Settings → Security to enroll biometrics first.'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: VSColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: VSColors.border),
              ),
              child: Text('Why?', style: GoogleFonts.outfit(
                fontSize: 11, color: VSColors.muted)),
            ),
          )
        else
          Switch(
            value: _biometricEnabled,
            onChanged: _toggleBiometric,
            activeColor: VSColors.teal,
          ),
      ]),
    );
  }

  // ── Reusable tiles ─────────────────────────────────────────────────

  Widget _switchTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    child: Row(children: [
      Container(
        width: 34, height: 34,
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(icon, color: iconColor, size: 18),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: GoogleFonts.outfit(
          fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text)),
        Text(subtitle, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted)),
      ])),
      Switch(value: value, onChanged: onChanged, activeColor: iconColor),
    ]),
  );

  Widget _navTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required VoidCallback onTap,
    String? badge,
  }) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(children: [
        Container(
          width: 34, height: 34,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, color: iconColor, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(title, style: GoogleFonts.outfit(
          fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
        ))),
        if (badge != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: VSColors.red.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(99),
            ),
            child: Text(badge, style: GoogleFonts.outfit(
              fontSize: 10, fontWeight: FontWeight.w700, color: VSColors.red)),
          ),
          const SizedBox(width: 6),
        ],
        const Icon(Icons.chevron_right, color: VSColors.muted, size: 18),
      ]),
    ),
  );

  Widget _infoTile({
    required IconData icon,
    required String title,
    required String value,
  }) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
    child: Row(children: [
      Icon(icon, color: VSColors.muted, size: 16),
      const SizedBox(width: 10),
      Expanded(child: Text(title, style: GoogleFonts.outfit(
        fontSize: 13, color: VSColors.text))),
      Text(value, style: GoogleFonts.outfit(fontSize: 12, color: VSColors.sub)),
    ]),
  );

  Widget _divider() => Divider(
    height: 1, indent: 14, endIndent: 14,
    color: VSColors.border.withValues(alpha: 0.5),
  );

  Widget _themeChip(String label, String value, IconData icon) {
    final isSelected = _themeMode == value;
    return Expanded(
      child: GestureDetector(
        onTap: () async {
          await VSStorage.setThemeMode(value);
          // Update global notifier so MaterialApp rebuilds immediately
          appThemeMode.value = switch (value) {
            'light'  => ThemeMode.light,
            'dark'   => ThemeMode.dark,
            _        => ThemeMode.system,
          };
          if (mounted) setState(() => _themeMode = value);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? VSColors.teal.withValues(alpha: 0.12)
                : VSColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? VSColors.teal : VSColors.border),
          ),
          child: Column(children: [
            Icon(icon, size: 18,
              color: isSelected ? VSColors.teal : VSColors.muted),
            const SizedBox(height: 4),
            Text(label, style: GoogleFonts.outfit(
              fontSize: 11,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
              color: isSelected ? VSColors.teal : VSColors.sub,
            )),
          ]),
        ),
      ),
    );
  }
}
