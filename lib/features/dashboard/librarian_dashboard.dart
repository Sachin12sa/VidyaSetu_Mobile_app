import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/models/user_model.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_quick_action.dart';
import '../../shared/widgets/vs_section_label.dart';
import '../../shared/widgets/vs_stat_box.dart';

class LibrarianDashboard extends StatelessWidget {
  const LibrarianDashboard({Key? key, required this.user}) : super(key: key);
  final UserModel user;

  static const _amber = VSColors.amber;

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning 👋';
    if (h < 17) return 'Good afternoon 👋';
    return 'Good evening 👋';
  }

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: () => client.dashboard(),
      skeletonRows: 5,
      builder: (res) {
        final d     = (res['data'] ?? {}) as Map<String, dynamic>;
        final stats = (d['stats'] ?? {}) as Map<String, dynamic>;
        final books = (d['recently_issued'] ?? d['issued_books'] ?? d['recent_books'] ?? []) as List;

        final booksIssued  = stats['books_issued_today'] ?? stats['issued_today'] ?? 0;
        final overdueBooks = stats['overdue_books']      ?? stats['overdue']      ?? 0;
        final totalBooks   = stats['total_books']        ?? stats['books_total']  ?? 0;
        final session      = stats['academic_session']   ?? d['academic_session'] ?? '';

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Welcome ───────────────────────────────────────────────
            VSGlowCard(
              color: _amber,
              customBackground: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1A1200), Color(0xFF2A1E00)],
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_greeting, style: GoogleFonts.outfit(
                  fontSize: 13, color: const Color(0xFFFCD34D).withOpacity(0.53),
                )),
                Text(user.name, style: GoogleFonts.outfit(
                  fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
                )),
                const SizedBox(height: 8),
                Row(children: [
                  const VSPill(label: 'Librarian', color: _amber),
                  const SizedBox(width: 6),
                  if (session.toString().isNotEmpty)
                    VSPill(label: session.toString(), color: VSColors.teal)
                  else
                    const VSPill(label: 'Library', color: VSColors.teal),
                ]),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Stats ─────────────────────────────────────────────────
            const VSSectionLabel(label: "Today's Overview"),
            Row(children: [
              VSStatBox(label: 'Books Issued', value: booksIssued.toString(), color: _amber),
              const SizedBox(width: 10),
              VSStatBox(
                label: 'Overdue Books',
                value: overdueBooks.toString(),
                color: VSColors.red,
                sub: overdueBooks != 0 ? 'Action needed' : 'All clear',
              ),
              const SizedBox(width: 10),
              VSStatBox(label: 'Total Books', value: totalBooks.toString(), color: VSColors.teal),
            ]),
            const SizedBox(height: 20),

            // ── Quick Actions ─────────────────────────────────────────
            const VSSectionLabel(label: 'Quick Actions'),
            VSCard(
              padding: const EdgeInsets.all(16),
              child: Row(children: const [
                VSQuickAction(icon: Icons.menu_book_outlined,    label: 'Issue Book',     color: _amber),
                VSQuickAction(icon: Icons.checklist_outlined,    label: 'Return Book',    color: VSColors.green),
                VSQuickAction(icon: Icons.search_outlined,       label: 'Search Catalog', color: VSColors.blue),
                VSQuickAction(icon: Icons.warning_amber_outlined,label: 'Overdue Alert',  color: VSColors.red),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Recently Issued Books ─────────────────────────────────
            const VSSectionLabel(label: 'Recently Issued Books', action: 'See all'),
            if (books.isEmpty)
              const VSEmptyState(
                icon: Icons.menu_book_outlined,
                title: 'No books issued today',
                subtitle: 'Recent book issues will appear here',
              )
            else
              ...books.take(5).map((b) {
                final title   = (b['book_title'] ?? b['title'] ?? 'Book').toString();
                final student = (b['student_name'] ?? b['issued_to'] ?? '').toString();
                final due     = (b['due_date']     ?? b['return_date'] ?? '').toString();
                final overdue = (b['is_overdue']   ?? b['overdue']    ?? false) == true;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: VSCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    child: Row(children: [
                      Container(
                        width: 38, height: 38,
                        decoration: BoxDecoration(
                          color: _amber.withOpacity(0.13),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _amber.withOpacity(0.2)),
                        ),
                        child: const Center(child: Text('📚', style: TextStyle(fontSize: 18))),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title, overflow: TextOverflow.ellipsis, style: GoogleFonts.outfit(
                          fontSize: 12, fontWeight: FontWeight.w700, color: VSColors.text,
                        )),
                        Text(
                          [if (student.isNotEmpty) student, if (due.isNotEmpty) 'Due: $due'].join(' · '),
                          style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
                        ),
                      ])),
                      const SizedBox(width: 8),
                      VSPill(
                        label: overdue ? 'Overdue' : 'Active',
                        color: overdue ? VSColors.red : VSColors.green,
                      ),
                    ]),
                  ),
                );
              }),
            const SizedBox(height: 4),

            // ── Book Search ───────────────────────────────────────────
            const VSSectionLabel(label: 'Book Search'),
            Container(
              decoration: BoxDecoration(
                color: VSColors.card,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: VSColors.border),
              ),
              child: Row(children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 14),
                  child: Icon(Icons.search, color: VSColors.muted, size: 16),
                ),
                Expanded(
                  child: TextField(
                    style: GoogleFonts.outfit(fontSize: 14, color: VSColors.text),
                    decoration: InputDecoration(
                      hintText: 'Search catalog…',
                      hintStyle: GoogleFonts.outfit(color: VSColors.muted, fontSize: 14),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6, runSpacing: 6,
              children: ['Science', 'Math', 'Nepali', 'History', 'English'].map((cat) =>
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: VSColors.card,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: VSColors.border),
                  ),
                  child: Text(cat, style: GoogleFonts.outfit(
                    fontSize: 11, fontWeight: FontWeight.w600, color: VSColors.sub,
                  )),
                ),
              ).toList(),
            ),
          ]),
        );
      },
    );
  }
}
