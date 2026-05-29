import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/api/api_client.dart';
import '../../core/models/user_model.dart';
import '../../core/storage/secure_storage.dart' show VSStorage;
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_section_label.dart';
import '../auth/school_selector_screen.dart';
import '../auth/change_password_screen.dart';
import '../settings/settings_screen.dart';
import '../../core/providers/vs_scope.dart';

class ProfileScreen extends StatefulWidget {
  final UserModel user;
  const ProfileScreen({Key? key, required this.user}) : super(key: key);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  // Locally updated fields after edit
  String? _phone;
  String? _address;

  void _showEditProfile(BuildContext context) {
    final client   = VSScope.of(context).client;
    final phoneCtrl   = TextEditingController(text: _phone ?? '');
    final addressCtrl = TextEditingController(text: _address ?? '');
    bool saving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: VSColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 20,
            bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 24,
          ),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text('Edit Profile', style: GoogleFonts.outfit(
                fontSize: 16, fontWeight: FontWeight.w800, color: VSColors.text,
              )),
              const Spacer(),
              GestureDetector(
                onTap: () => Navigator.pop(sheetCtx),
                child: const Icon(Icons.close, color: VSColors.muted, size: 20),
              ),
            ]),
            const SizedBox(height: 4),
            Text('Update your contact information', style: GoogleFonts.outfit(
              fontSize: 12, color: VSColors.sub,
            )),
            const SizedBox(height: 16),
            _sheetFieldLabel('MOBILE NUMBER'),
            const SizedBox(height: 6),
            _sheetInput(phoneCtrl, 'e.g. 98XXXXXXXX', Icons.phone_outlined, TextInputType.phone),
            const SizedBox(height: 12),
            _sheetFieldLabel('ADDRESS'),
            const SizedBox(height: 6),
            _sheetInput(addressCtrl, 'Your current address', Icons.location_on_outlined, TextInputType.streetAddress),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: saving ? null : () async {
                  setSheet(() => saving = true);
                  try {
                    await client.updateProfile({
                      if (phoneCtrl.text.trim().isNotEmpty)   'mobile_number':    phoneCtrl.text.trim(),
                      if (addressCtrl.text.trim().isNotEmpty) 'current_address':  addressCtrl.text.trim(),
                    });
                    if (mounted) setState(() {
                      if (phoneCtrl.text.trim().isNotEmpty)   _phone   = phoneCtrl.text.trim();
                      if (addressCtrl.text.trim().isNotEmpty) _address = addressCtrl.text.trim();
                    });
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Profile updated!'), backgroundColor: VSColors.green),
                      );
                    }
                  } catch (e) {
                    setSheet(() => saving = false);
                    if (sheetCtx.mounted) {
                      ScaffoldMessenger.of(sheetCtx).showSnackBar(
                        SnackBar(content: Text('Failed: $e')),
                      );
                    }
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: VSColors.teal,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                  elevation: 0,
                ),
                child: saving
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                    : Text('Save Changes', style: GoogleFonts.outfit(
                        fontSize: 14, fontWeight: FontWeight.w700, color: Colors.black,
                      )),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _sheetFieldLabel(String text) => Text(text, style: GoogleFonts.outfit(
    fontSize: 10, fontWeight: FontWeight.w700, color: VSColors.sub, letterSpacing: 0.8,
  ));

  Widget _sheetInput(TextEditingController ctrl, String hint, IconData icon, TextInputType type) =>
    Container(
      decoration: BoxDecoration(
        color: VSColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: VSColors.border),
      ),
      child: Row(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Icon(icon, size: 16, color: VSColors.muted),
        ),
        Expanded(child: TextField(
          controller: ctrl,
          keyboardType: type,
          style: GoogleFonts.outfit(fontSize: 13, color: VSColors.text),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.outfit(color: VSColors.muted, fontSize: 13),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
          ),
        )),
      ]),
    );

  void _showInfoDialog(BuildContext context, String title, String body) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: VSColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(title, style: GoogleFonts.outfit(
          fontSize: 16, fontWeight: FontWeight.w800, color: VSColors.text,
        )),
        content: Text(body, style: GoogleFonts.outfit(
          fontSize: 13, color: VSColors.sub, height: 1.6,
        )),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('OK', style: GoogleFonts.outfit(
              color: VSColors.teal, fontWeight: FontWeight.w700,
            )),
          ),
        ],
      ),
    );
  }

  void _showLanguageDialog(BuildContext context) {
    // Currently English-only; structure is ready for i18n expansion
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: VSColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Language', style: GoogleFonts.outfit(
          fontSize: 16, fontWeight: FontWeight.w800, color: VSColors.text,
        )),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          _langOption(context, '🇬🇧', 'English', true),
          const Divider(color: VSColors.border, height: 1),
          _langOption(context, '🇳🇵', 'नेपाली (Nepali)', false),
        ]),
      ),
    );
  }

  Widget _langOption(BuildContext context, String flag, String name, bool active) =>
      ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Text(flag, style: const TextStyle(fontSize: 22)),
        title: Text(name, style: GoogleFonts.outfit(
          fontSize: 14, color: VSColors.text,
          fontWeight: active ? FontWeight.w700 : FontWeight.w400,
        )),
        trailing: active
            ? const Icon(Icons.check_rounded, color: VSColors.teal, size: 18)
            : null,
        onTap: () {
          Navigator.pop(context);
          if (!active) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
              content: Text('Nepali language support coming soon!'),
            ));
          }
        },
      );

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const VSSectionLabel(label: 'Profile'),
        // Avatar + info
        VSCard(
          padding: const EdgeInsets.all(20),
          child: Row(children: [
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [
                  user.accentColor.withValues(alpha: 0.3),
                  user.accentColor.withValues(alpha: 0.1),
                ]),
                borderRadius: BorderRadius.circular(18),
              ),
              alignment: Alignment.center,
              child: Text(
                user.name.length >= 2
                    ? user.name.substring(0, 2).toUpperCase()
                    : user.name.toUpperCase(),
                style: GoogleFonts.outfit(
                  fontSize: 24, fontWeight: FontWeight.w900, color: user.accentColor,
                )),
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(user.name, style: GoogleFonts.outfit(
                fontSize: 17, fontWeight: FontWeight.w800, color: VSColors.text,
              )),
              Text(user.email, style: GoogleFonts.outfit(
                fontSize: 11, color: VSColors.sub,
              )),
              if (_phone != null || _address != null) ...[
                const SizedBox(height: 4),
                if (_phone != null)
                  Text(_phone!, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted)),
                if (_address != null)
                  Text(_address!, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted)),
              ],
              const SizedBox(height: 6),
              Row(children: [
                VSPill(label: user.designationLabel ?? user.roleLabel, color: user.accentColor),
                const SizedBox(width: 6),
                VSPill(
                  label: VSScope.of(context).subdomain.toUpperCase(),
                  color: VSColors.teal,
                ),
              ]),
            ])),
          ]),
        ),
        const SizedBox(height: 20),
        const VSSectionLabel(label: 'Account'),
        _SettingSection(items: [
          _SettingItem(Icons.person_outline, 'Edit Profile', VSColors.teal, () {
            _showEditProfile(context);
          }),
          _SettingItem(Icons.lock_outline, 'Change Password', VSColors.blue, () {
            VSScope.push(context, const ChangePasswordScreen());
          }),
          _SettingItem(Icons.notifications_outlined, 'Notifications', VSColors.orange, () {
            VSScope.pushPage(context, 'Settings', SettingsScreen(user: user));
          }),
          _SettingItem(Icons.language_outlined, 'Language', VSColors.purple, () {
            _showLanguageDialog(context);
          }),
        ]),
        const SizedBox(height: 20),
        const VSSectionLabel(label: 'App'),
        _SettingSection(items: [
          _SettingItem(Icons.info_outline, 'About Shikshara', VSColors.teal, () {
            _showInfoDialog(context, 'About Shikshara',
              'Shikshara v1.0.0\n\nRun Your School, The Smart Way.\n\nA complete school management platform for students, teachers, parents, and staff.');
          }),
          _SettingItem(Icons.help_outline, 'Help & Support', VSColors.blue, () {
            _showInfoDialog(context, 'Help & Support',
              'For assistance, contact your school administrator.\n\nEmail: support@vidyasetu.com\n\nWe typically respond within 24 hours.');
          }),
          _SettingItem(Icons.privacy_tip_outlined, 'Privacy Policy', VSColors.muted, () {
            _showInfoDialog(context, 'Privacy Policy',
              'Shikshara collects only the information required to run your school account. Your data is stored securely and never shared with third parties.\n\nFor the full policy visit: vidyasetu.com/privacy');
          }),
        ]),
        const SizedBox(height: 20),
        _LogoutButton(user: user),
        const SizedBox(height: 12),
        Center(child: Text('Shikshara · Run Your School, The Smart Way\nv1.0.0',
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted, height: 1.6),
        )),
      ]),
    );
  }
}

class _SettingSection extends StatelessWidget {
  const _SettingSection({required this.items});
  final List<_SettingItem> items;

  @override
  Widget build(BuildContext context) => VSCard(
    padding: const EdgeInsets.all(0),
    child: Column(children: items.asMap().entries.map((e) {
      final i = e.key;
      final item = e.value;
      return GestureDetector(
        onTap: item.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            border: i < items.length - 1
                ? const Border(bottom: BorderSide(color: VSColors.border))
                : null,
          ),
          child: Row(children: [
            Container(
              width: 32, height: 32,
              decoration: BoxDecoration(
                color: item.color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(item.icon, size: 16, color: item.color),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(item.label, style: GoogleFonts.outfit(
              fontSize: 14, fontWeight: FontWeight.w500, color: VSColors.text,
            ))),
            const Icon(Icons.chevron_right, size: 16, color: VSColors.muted),
          ]),
        ),
      );
    }).toList()),
  );
}

class _SettingItem {
  const _SettingItem(this.icon, this.label, this.color, this.onTap);
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
}

class _LogoutButton extends StatelessWidget {
  const _LogoutButton({required this.user});
  final UserModel user;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _logout(context),
        icon: const Icon(Icons.logout_outlined, size: 18, color: VSColors.red),
        label: Text('Sign Out', style: GoogleFonts.outfit(
          fontSize: 14, fontWeight: FontWeight.w700, color: VSColors.red,
        )),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 14),
          side: BorderSide(color: VSColors.red.withValues(alpha: 0.3)),
          backgroundColor: VSColors.red.withValues(alpha: 0.06),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: VSColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Sign Out?', style: GoogleFonts.outfit(
          fontWeight: FontWeight.w800, color: VSColors.text,
        )),
        content: Text('You will need to login again to access Shikshara.',
          style: GoogleFonts.outfit(color: VSColors.sub, fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: GoogleFonts.outfit(color: VSColors.muted)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: VSColors.red,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text('Sign Out', style: GoogleFonts.outfit(
              fontWeight: FontWeight.w700, color: Colors.white,
            )),
          ),
        ],
      ),
    );

    if (confirm == true && context.mounted) {
      try {
        final subdomain = await VSStorage.getSubdomain();
        if (subdomain != null) {
          final client = ApiClient(subdomain);
          await client.logout();
        }
      } catch (_) {}
      await VSStorage.clearAll();
      if (context.mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const SchoolSelectorScreen()),
          (_) => false,
        );
      }
    }
  }
}
