import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_section_label.dart';

/// Admin "People" screen — staff / employee directory.
/// Search by name · filter by designation · view details.
class AdminPeopleScreen extends StatefulWidget {
  const AdminPeopleScreen({Key? key}) : super(key: key);

  @override
  State<AdminPeopleScreen> createState() => _AdminPeopleScreenState();
}

class _AdminPeopleScreenState extends State<AdminPeopleScreen> {
  final _searchCtrl = TextEditingController();
  String _query      = '';
  String? _designation;
  int    _refreshKey = 0;

  static const _designations = [
    ('all',           'All',        VSColors.teal),
    ('teacher',       'Teachers',   VSColors.blue),
    ('principal',     'Principal',  VSColors.red),
    ('vice_principal','Vice Prin.', VSColors.red),
    ('accountant',    'Accountant', VSColors.green),
    ('librarian',     'Librarian',  VSColors.amber),
    ('receptionist',  'Reception',  VSColors.violet),
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // ── Filter header ──────────────────────────────────────────
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const VSSectionLabel(label: 'STAFF & EMPLOYEES'),
          const SizedBox(height: 12),

          // Search bar
          Container(
            decoration: BoxDecoration(
              color: VSColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: VSColors.border),
            ),
            child: Row(children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Icon(Icons.search_rounded,
                    color: VSColors.muted, size: 18),
              ),
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() {
                    _query = v.toLowerCase();
                    _refreshKey++;
                  }),
                  style: GoogleFonts.outfit(
                      fontSize: 13, color: VSColors.text),
                  decoration: InputDecoration(
                    hintText: 'Search by name…',
                    hintStyle: GoogleFonts.outfit(
                        color: VSColors.muted, fontSize: 13),
                    border: InputBorder.none,
                    contentPadding:
                        const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              if (_query.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    _searchCtrl.clear();
                    setState(() {
                      _query = '';
                      _refreshKey++;
                    });
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Icon(Icons.close_rounded,
                        color: VSColors.muted, size: 16),
                  ),
                ),
            ]),
          ),

          // Designation filter chips
          const SizedBox(height: 10),
          SizedBox(
            height: 32,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _designations.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final (val, label, color) = _designations[i];
                final active = val == 'all'
                    ? _designation == null
                    : _designation == val;
                return GestureDetector(
                  onTap: () => setState(() {
                    _designation = val == 'all' ? null : val;
                    _refreshKey++;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 13, vertical: 6),
                    decoration: BoxDecoration(
                      color: active
                          ? color.withValues(alpha: 0.12)
                          : VSColors.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: active
                            ? color.withValues(alpha: 0.4)
                            : VSColors.border,
                      ),
                    ),
                    child: Text(label,
                        style: GoogleFonts.outfit(
                          fontSize: 11.5,
                          fontWeight: active
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: active ? color : VSColors.muted,
                        )),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ]),
      ),

      // ── Staff list ─────────────────────────────────────────────
      Expanded(
        child: VSFutureScreen<Map<String, dynamic>>(
          key: ValueKey(_refreshKey),
          future: () => client.staffList(
            q:           _query.isEmpty ? null : _query,
            designation: _designation,
          ),
          skeletonRows: 8,
          builder: (res) {
            // StaffApiController returns: { data: { staff: [...], total: N } }
            final outer = res['data'] ?? res;
            final list = (outer is Map
                ? (outer['staff'] ?? outer['employees'] ?? outer['data'] ?? [])
                : (outer is List ? outer : [])) as List;

            if (list.isEmpty) {
              return VSEmptyState(
                icon: Icons.badge_outlined,
                title: _designation != null
                    ? 'No ${_designation}s found'
                    : 'No staff found',
                subtitle: _query.isNotEmpty
                    ? 'Try a different name'
                    : 'Staff records will appear here once added',
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              itemCount: list.length,
              itemBuilder: (_, i) =>
                  _StaffRow(staff: list[i] as Map<String, dynamic>),
            );
          },
        ),
      ),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Staff row tile
// ─────────────────────────────────────────────────────────────────────────────

class _StaffRow extends StatelessWidget {
  const _StaffRow({required this.staff});
  final Map<String, dynamic> staff;

  static Color _designationColor(String d) {
    switch (d) {
      case 'teacher':        return VSColors.blue;
      case 'principal':
      case 'vice_principal': return VSColors.red;
      case 'accountant':     return VSColors.green;
      case 'librarian':      return VSColors.amber;
      case 'receptionist':   return VSColors.violet;
      default:               return VSColors.muted;
    }
  }

  static String _designationLabel(String d) {
    switch (d) {
      case 'teacher':        return 'Teacher';
      case 'principal':      return 'Principal';
      case 'vice_principal': return 'Vice Principal';
      case 'accountant':     return 'Accountant';
      case 'librarian':      return 'Librarian';
      case 'receptionist':   return 'Receptionist';
      default:               return 'Staff';
    }
  }

  @override
  Widget build(BuildContext context) {
    final name        = (staff['name'] ?? 'Employee').toString();
    final designation = (staff['designation'] ?? staff['role'] ?? '').toString();
    final department  = (staff['department'] ?? staff['subject'] ?? '').toString();
    final joinDate    = (staff['join_date'] ?? staff['joining_date'] ?? staff['created_at'] ?? '').toString();
    final isActive    = staff['is_active'] ?? staff['status'] == 'active' ?? true;
    final color       = _designationColor(designation);
    final label       = _designationLabel(designation);
    final initials    = name.trim().split(' ').take(2)
        .map((w) => w.isNotEmpty ? w[0] : '').join().toUpperCase();

    return GestureDetector(
      onTap: () => _showDetail(context),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: VSColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: VSColors.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            // Avatar
            Container(
              width: 44, height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: color.withValues(alpha: 0.2)),
              ),
              alignment: Alignment.center,
              child: Text(initials,
                  style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: color)),
            ),
            const SizedBox(width: 12),

            // Info
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(children: [
                  Expanded(
                    child: Text(name,
                        style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: VSColors.text)),
                  ),
                  if (!isActive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: VSColors.muted.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text('Inactive',
                          style: GoogleFonts.outfit(
                              fontSize: 9, color: VSColors.muted)),
                    ),
                ]),
                const SizedBox(height: 3),
                Wrap(spacing: 6, children: [
                  _MiniTag(label, color),
                  if (department.isNotEmpty) _MiniTag(department, VSColors.sub),
                ]),
                if (joinDate.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Joined: ${joinDate.length > 10 ? joinDate.substring(0, 10) : joinDate}',
                    style: GoogleFonts.outfit(
                        fontSize: 10, color: VSColors.muted),
                  ),
                ],
              ]),
            ),

            const Icon(Icons.chevron_right_rounded,
                color: VSColors.muted, size: 18),
          ]),
        ),
      ),
    );
  }

  void _showDetail(BuildContext context) {
    final name        = (staff['name'] ?? 'Employee').toString();
    final designation = (staff['designation'] ?? '').toString();
    final phone       = (staff['phone'] ?? staff['contact'] ?? '').toString();
    final email       = (staff['email'] ?? '').toString();
    final department  = (staff['department'] ?? staff['subject'] ?? '').toString();
    final joinDate    = (staff['join_date'] ?? staff['joining_date'] ?? '').toString();
    final color       = _designationColor(designation);
    final label       = _designationLabel(designation);
    final initials    = name.trim().split(' ').take(2)
        .map((w) => w.isNotEmpty ? w[0] : '').join().toUpperCase();

    showModalBottomSheet(
      context: context,
      backgroundColor: VSColors.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
        child: Column(mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Header row
          Row(children: [
            Container(
              width: 52, height: 52,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.13),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: color.withValues(alpha: 0.25)),
              ),
              alignment: Alignment.center,
              child: Text(initials,
                  style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: color)),
            ),
            const SizedBox(width: 14),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
              Text(name,
                  style: GoogleFonts.outfit(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: VSColors.text)),
              const SizedBox(height: 4),
              VSPill(label: label, color: color),
            ])),
            GestureDetector(
              onTap: () => Navigator.pop(ctx),
              child: const Icon(Icons.close,
                  color: VSColors.muted, size: 20),
            ),
          ]),

          const SizedBox(height: 18),
          const Divider(height: 1, color: VSColors.border),
          const SizedBox(height: 14),

          // Detail items
          if (department.isNotEmpty)
            _DetailRow(Icons.work_outline, 'Department / Subject', department),
          if (phone.isNotEmpty)
            _DetailRow(Icons.phone_outlined, 'Phone', phone),
          if (email.isNotEmpty)
            _DetailRow(Icons.email_outlined, 'Email', email),
          if (joinDate.isNotEmpty)
            _DetailRow(Icons.calendar_today_outlined, 'Joined',
                joinDate.length > 10 ? joinDate.substring(0, 10) : joinDate),
          if (department.isEmpty && phone.isEmpty && email.isEmpty && joinDate.isEmpty)
            Text('No additional details available.',
                style: GoogleFonts.outfit(
                    fontSize: 13, color: VSColors.muted)),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

class _MiniTag extends StatelessWidget {
  const _MiniTag(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.10),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(label,
        style: GoogleFonts.outfit(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: color)),
  );
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.icon, this.label, this.value);
  final IconData icon;
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 15, color: VSColors.muted),
      const SizedBox(width: 10),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label,
            style: GoogleFonts.outfit(
                fontSize: 10, color: VSColors.muted)),
        Text(value,
            style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: VSColors.text)),
      ]),
    ]),
  );
}
