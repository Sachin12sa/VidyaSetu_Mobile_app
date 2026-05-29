import 'dart:async';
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

class LibrarianDashboard extends StatefulWidget {
  const LibrarianDashboard({Key? key, required this.user}) : super(key: key);
  final UserModel user;

  @override
  State<LibrarianDashboard> createState() => _LibrarianDashboardState();
}

class _LibrarianDashboardState extends State<LibrarianDashboard> {
  static const _amber = VSColors.amber;

  final _searchCtrl = TextEditingController();
  Timer? _debounce;
  List _searchResults = [];
  bool _searching = false;
  String _lastQuery = '';

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning 👋';
    if (h < 17) return 'Good afternoon 👋';
    return 'Good evening 👋';
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query, client) {
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      setState(() { _searchResults = []; _searching = false; _lastQuery = ''; });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () async {
      if (!mounted) return;
      setState(() { _searching = true; _lastQuery = query.trim(); });
      try {
        final res = await client.librarySearch(query.trim());
        final raw = res['data'];
        final results = (raw is List ? raw
            : (raw is Map ? (raw['results'] ?? raw['books'] ?? []) : [])) as List;
        if (mounted) setState(() { _searchResults = results; _searching = false; });
      } catch (_) {
        if (mounted) setState(() { _searching = false; });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: () => client.dashboard(),
      skeletonRows: 5,
      builder: (res) {
        final d     = (res['data'] ?? {}) as Map<String, dynamic>;
        final stats = (d['stats'] ?? {}) as Map<String, dynamic>;
        final books    = (d['recently_issued'] ?? d['issued_books'] ?? d['recent_books'] ?? []) as List;
        final dueToday = (d['due_today'] ?? d['returns_today'] ?? []) as List;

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
                  fontSize: 13, color: const Color(0xFFFCD34D).withValues(alpha: 0.53),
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

            // ── Due Returns Today (timeline) ──────────────────────────
            if (dueToday.isNotEmpty) ...[
              const VSSectionLabel(label: 'Due Returns Today'),
              ...dueToday.asMap().entries.map((entry) {
                final i = entry.key;
                final b = entry.value as Map;
                final title    = (b['book_title'] ?? b['title'] ?? 'Book').toString();
                final student  = (b['student_name'] ?? b['issued_to'] ?? '').toString();
                final dueTime  = (b['due_date'] ?? b['return_date'] ?? '').toString();
                final overdue  = (b['is_overdue'] ?? b['overdue'] ?? false) == true;
                final returned = (b['is_returned'] ?? b['returned'] ?? false) == true;
                final accentColor = returned ? VSColors.muted : overdue ? VSColors.red : _amber;
                final statusLabel = returned ? 'Returned' : overdue ? 'Overdue' : i == 0 ? 'Next' : '';

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(
                      width: 44,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        const SizedBox(height: 12),
                        Text(
                          dueTime.isNotEmpty ? dueTime.split(' ').first : 'Today',
                          style: GoogleFonts.outfit(fontSize: 10, fontWeight: FontWeight.w700,
                            color: overdue ? VSColors.red : VSColors.muted),
                        ),
                      ]),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: returned ? VSColors.card
                              : overdue ? VSColors.red.withValues(alpha: 0.07) : VSColors.card,
                          border: Border(
                            left: BorderSide(color: accentColor, width: 3),
                            top: BorderSide(color: VSColors.border, width: 1),
                            right: BorderSide(color: VSColors.border, width: 1),
                            bottom: BorderSide(color: VSColors.border, width: 1),
                          ),
                          borderRadius: const BorderRadius.only(
                            topRight: Radius.circular(12),
                            bottomRight: Radius.circular(12),
                          ),
                        ),
                        child: Row(children: [
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(title, style: GoogleFonts.outfit(
                              fontSize: 13, fontWeight: FontWeight.w700,
                              color: returned ? VSColors.muted : VSColors.text,
                            )),
                            if (student.isNotEmpty)
                              Text(student, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
                          ])),
                          if (statusLabel.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: accentColor.withValues(alpha: 0.3)),
                              ),
                              child: Text(statusLabel, style: GoogleFonts.outfit(
                                fontSize: 10, fontWeight: FontWeight.w700, color: accentColor,
                              )),
                            ),
                        ]),
                      ),
                    ),
                  ]),
                );
              }),
              const SizedBox(height: 12),
            ],

            // ── Recently Issued Books ─────────────────────────────────
            VSSectionLabel(
              label: 'Recently Issued Books',
              action: 'See all',
              onAction: () => VSScope.switchTab(context, 'library'),
            ),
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
                          color: _amber.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _amber.withValues(alpha: 0.2)),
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
            VSSectionLabel(
              label: 'Book Search',
              action: 'See all',
              onAction: () => VSScope.switchTab(context, 'library'),
            ),
            Container(
              decoration: BoxDecoration(
                color: VSColors.card,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: VSColors.border),
              ),
              child: Row(children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: _searching
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: _amber))
                      : const Icon(Icons.search, color: VSColors.muted, size: 16),
                ),
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (q) => _onSearchChanged(q, client),
                    style: GoogleFonts.outfit(fontSize: 14, color: VSColors.text),
                    decoration: InputDecoration(
                      hintText: 'Search catalog…',
                      hintStyle: GoogleFonts.outfit(color: VSColors.muted, fontSize: 14),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
                if (_searchCtrl.text.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      _searchCtrl.clear();
                      setState(() { _searchResults = []; _lastQuery = ''; });
                    },
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: Icon(Icons.close, color: VSColors.muted, size: 16),
                    ),
                  ),
              ]),
            ),
            if (_searchResults.isNotEmpty) ...[
              const SizedBox(height: 8),
              ...(_searchResults.take(5).map((b) {
                final title    = (b['title'] ?? b['book_title'] ?? 'Book').toString();
                final author   = (b['author'] ?? '').toString();
                final copies   = b['available_copies'] ?? b['copies'] ?? 0;
                final avail    = b['status']?.toString().toLowerCase() != 'unavailable' && copies != 0;
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: VSCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(children: [
                      const Text('📖', style: TextStyle(fontSize: 18)),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title, overflow: TextOverflow.ellipsis, style: GoogleFonts.outfit(
                          fontSize: 12, fontWeight: FontWeight.w700, color: VSColors.text,
                        )),
                        if (author.isNotEmpty)
                          Text(author, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
                      ])),
                      VSPill(label: avail ? 'Available' : 'Out', color: avail ? VSColors.green : VSColors.red),
                    ]),
                  ),
                );
              })),
            ] else if (_lastQuery.isNotEmpty && !_searching)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Center(child: Text('No books found for "$_lastQuery"',
                  style: GoogleFonts.outfit(fontSize: 12, color: VSColors.muted))),
              ),
          ]),
        );
      },
    );
  }
}
