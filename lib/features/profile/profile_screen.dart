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
import '../../core/providers/vs_scope.dart';

class ProfileScreen extends StatelessWidget {
  final UserModel user;
  const ProfileScreen({Key? key, required this.user}) : super(key: key);

  @override
  Widget build(BuildContext context) {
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
                  user.accentColor.withOpacity(0.3),
                  user.accentColor.withOpacity(0.1),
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
              Text(user.email ?? '', style: GoogleFonts.outfit(
                fontSize: 11, color: VSColors.sub,
              )),
              const SizedBox(height: 6),
              Row(children: [
                VSPill(label: user.designationLabel ?? user.roleLabel, color: user.accentColor),
                const SizedBox(width: 6),
                const VSPill(label: 'SSSs', color: VSColors.teal),
              ]),
            ])),
          ]),
        ),
        const SizedBox(height: 20),
        const VSSectionLabel(label: 'Account'),
        _SettingSection(items: [
          _SettingItem(Icons.person_outline, 'Edit Profile', VSColors.teal, () {}),
          _SettingItem(Icons.lock_outline, 'Change Password', VSColors.blue, () {
            Navigator.push(context, MaterialPageRoute(
              builder: (_) => const ChangePasswordScreen(),
            ));
          }),
          _SettingItem(Icons.notifications_outlined, 'Notifications', VSColors.orange, () {}),
          _SettingItem(Icons.language_outlined, 'Language', VSColors.purple, () {}),
        ]),
        const SizedBox(height: 20),
        const VSSectionLabel(label: 'App'),
        _SettingSection(items: [
          _SettingItem(Icons.info_outline, 'About VidyaSetu', VSColors.teal, () {}),
          _SettingItem(Icons.help_outline, 'Help & Support', VSColors.blue, () {}),
          _SettingItem(Icons.privacy_tip_outlined, 'Privacy Policy', VSColors.muted, () {}),
        ]),
        const SizedBox(height: 20),
        _LogoutButton(user: user),
        const SizedBox(height: 12),
        Center(child: Text('VidyaSetu · Bridge of Education\nv1.0.0',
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
                color: item.color.withOpacity(0.12),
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
          side: BorderSide(color: VSColors.red.withOpacity(0.3)),
          backgroundColor: VSColors.red.withOpacity(0.06),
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
        content: Text('You will need to login again to access VidyaSetu.',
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
