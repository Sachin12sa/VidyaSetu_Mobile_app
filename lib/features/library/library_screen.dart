import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_section_label.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({Key? key}) : super(key: key);
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen>
    with SingleTickerProviderStateMixin {
  TabController? _tab;
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _searchResults = [];
  bool _searching = false;
  String _lastQuery = '';
  int _refreshKey = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Init tab controller once — needs VSScope so can't be in initState
    if (_tab == null) {
      _tab = TabController(length: _isLibrarian ? 3 : 2, vsync: this);
    }
  }

  @override
  void dispose() {
    _tab?.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  bool get _isLibrarian {
    final scope = VSScope.of(context);
    return scope.user.tabRole == 'librarian' || scope.user.userType == 1;
  }

  Future<void> _search(String q) async {
    if (q.trim().isEmpty || q == _lastQuery) return;
    _lastQuery = q.trim();
    setState(() => _searching = true);
    try {
      final res = await VSScope.of(context).client.librarySearch(q.trim());
      final rawData = res['data'];
      final list = (rawData is List
          ? rawData
          : (rawData is Map ? (rawData['results'] ?? rawData['data'] ?? []) : [])) as List;
      if (mounted) {
        setState(() {
          _searchResults = list.map((b) => Map<String, dynamic>.from(b as Map)).toList();
          _searching = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final client      = VSScope.of(context).client;
    final isLibrarian = _isLibrarian;

    return LayoutBuilder(
      builder: (ctx, constraints) {
        // Remaining screen height after header (roughly 220px for app bar + tab bar + section label)
        final tabHeight = (MediaQuery.of(ctx).size.height - 250).clamp(300.0, 900.0);
        return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const VSSectionLabel(label: 'Library'),
        // Tabs
        Container(
          decoration: BoxDecoration(
            color: VSColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: VSColors.border),
          ),
          child: TabBar(
            controller: _tab,
            indicator: BoxDecoration(
              color: VSColors.teal.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            labelColor: VSColors.teal,
            unselectedLabelColor: VSColors.sub,
            labelStyle: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w700),
            unselectedLabelStyle: GoogleFonts.outfit(fontSize: 12),
            dividerColor: Colors.transparent,
            tabs: [
              const Tab(text: 'My Books'),
              if (isLibrarian) const Tab(text: 'Issued'),
              const Tab(text: 'Search'),
            ],
          ),
        ),
        const SizedBox(height: 14),

        SizedBox(
          height: tabHeight,
          child: TabBarView(
            controller: _tab,
            children: [
              // ── My Books ──────────────────────────────────────
              VSFutureScreen<Map<String, dynamic>>(
                key: ValueKey(_refreshKey),
                future: client.libraryMyBooks,
                skeletonRows: 4,
                builder: (res) {
                  final rawData = res['data'];
                  final list = (rawData is List
                      ? rawData
                      : (rawData is Map ? (rawData['books'] ?? rawData['data'] ?? []) : [])) as List;
                  if (list.isEmpty) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                VSColors.blue.withValues(alpha: 0.08),
                                VSColors.teal.withValues(alpha: 0.04),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: VSColors.border),
                          ),
                          child: Column(children: [
                            Container(
                              width: 56, height: 56,
                              decoration: BoxDecoration(
                                color: VSColors.teal.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(Icons.menu_book_outlined,
                                  color: VSColors.teal, size: 28),
                            ),
                            const SizedBox(height: 12),
                            Text('No books issued yet', style: GoogleFonts.outfit(
                              fontSize: 15, fontWeight: FontWeight.w700, color: VSColors.text,
                            )),
                            const SizedBox(height: 4),
                            Text('Books you borrow from the library will appear here',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.outfit(fontSize: 12, color: VSColors.muted, height: 1.5)),
                          ]),
                        ),
                        const SizedBox(height: 20),
                        Text('BROWSE CATALOG', style: GoogleFonts.outfit(
                          fontSize: 10, fontWeight: FontWeight.w700,
                          color: VSColors.sub, letterSpacing: 1.0)),
                        const SizedBox(height: 8),
                        Row(children: [
                          _CatalogChip(icon: '📖', label: 'All Books',
                            onTap: () => _tab?.animateTo(isLibrarian ? 2 : 1)),
                          const SizedBox(width: 10),
                          _CatalogChip(icon: '🔬', label: 'Science',
                            onTap: () => _tab?.animateTo(isLibrarian ? 2 : 1)),
                          const SizedBox(width: 10),
                          _CatalogChip(icon: '📐', label: 'Math',
                            onTap: () => _tab?.animateTo(isLibrarian ? 2 : 1)),
                        ]),
                      ],
                    );
                  }
                  return ListView.builder(
                    physics: const NeverScrollableScrollPhysics(),
                    shrinkWrap: true,
                    itemCount: list.length,
                    itemBuilder: (_, i) => _BookIssueRow(
                      issue: Map<String, dynamic>.from(list[i] as Map),
                      isLibrarian: isLibrarian,
                      onReturned: () => setState(() => _refreshKey++),
                    ),
                  );
                },
              ),

              // ── Issued Books (librarian) ───────────────────────
              if (isLibrarian)
                VSFutureScreen<Map<String, dynamic>>(
                  key: ValueKey('issued-$_refreshKey'),
                  future: client.libraryIssued,
                  skeletonRows: 5,
                  builder: (res) {
                    final rawData = res['data'];
                    final list = (rawData is List
                        ? rawData
                        : (rawData is Map ? (rawData['issues'] ?? rawData['data'] ?? []) : [])) as List;

                    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Text('${list.length} issued', style: GoogleFonts.outfit(
                          fontSize: 11, color: VSColors.muted)),
                        const Spacer(),
                        GestureDetector(
                          onTap: () => _showIssueSheet(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: VSColors.teal.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: VSColors.teal.withValues(alpha: 0.3)),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              const Icon(Icons.add_rounded, color: VSColors.teal, size: 14),
                              const SizedBox(width: 4),
                              Text('Issue Book', style: GoogleFonts.outfit(
                                fontSize: 11, fontWeight: FontWeight.w700, color: VSColors.teal)),
                            ]),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 8),
                      if (list.isEmpty)
                        const VSEmptyState(
                          icon: Icons.library_books_outlined,
                          title: 'No books currently issued',
                          subtitle: 'Issued books will appear here',
                        )
                      else
                        ...list.map((issue) => _LibrarianIssueRow(
                          issue: Map<String, dynamic>.from(issue as Map),
                          onReturned: () => setState(() => _refreshKey++),
                        )),
                    ]);
                  },
                ),

              // ── Search Catalog ─────────────────────────────────
              Column(children: [
                TextField(
                  controller: _searchCtrl,
                  style: GoogleFonts.outfit(fontSize: 13, color: VSColors.text),
                  decoration: InputDecoration(
                    hintText: 'Search by title or author...',
                    hintStyle: GoogleFonts.outfit(fontSize: 13, color: VSColors.muted),
                    prefixIcon: const Icon(Icons.search_outlined, color: VSColors.muted, size: 18),
                    suffixIcon: _searching
                        ? const Padding(padding: EdgeInsets.all(12),
                            child: SizedBox(width: 16, height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2)))
                        : null,
                    filled: true, fillColor: VSColors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: VSColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: VSColors.border),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                  ),
                  onSubmitted: _search,
                  textInputAction: TextInputAction.search,
                ),
                const SizedBox(height: 12),
                if (_searchResults.isEmpty && _lastQuery.isNotEmpty && !_searching)
                  const VSEmptyState(
                    icon: Icons.search_off_outlined,
                    title: 'No books found',
                    subtitle: 'Try a different title or author name',
                  )
                else
                  Expanded(
                    child: ListView.builder(
                      itemCount: _searchResults.length,
                      itemBuilder: (_, i) {
                        final b       = _searchResults[i];
                        final title   = (b['title']  ?? 'Book').toString();
                        final author  = (b['author'] ?? '').toString();
                        final isbn    = (b['isbn']   ?? '').toString();
                        final copies  = b['available_copies'] ?? 0;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: VSCard(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Row(children: [
                              Container(
                                width: 36, height: 36,
                                decoration: BoxDecoration(
                                  color: VSColors.blue.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(Icons.book_outlined, color: VSColors.blue, size: 18),
                              ),
                              const SizedBox(width: 10),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(title, style: GoogleFonts.outfit(
                                  fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                                ), maxLines: 1, overflow: TextOverflow.ellipsis),
                                Text([if (author.isNotEmpty) author, if (isbn.isNotEmpty) 'ISBN: $isbn'].join(' · '),
                                  style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
                              ])),
                              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                                VSPill(
                                  label: copies > 0 ? '$copies available' : 'All issued',
                                  color: copies > 0 ? VSColors.green : VSColors.red,
                                ),
                                if (isLibrarian && copies > 0) ...[
                                  const SizedBox(height: 4),
                                  GestureDetector(
                                    onTap: () => _showIssueSheet(context, bookId: b['id'] as int?),
                                    child: Text('Issue →', style: GoogleFonts.outfit(
                                      fontSize: 10, color: VSColors.teal, fontWeight: FontWeight.w700)),
                                  ),
                                ],
                              ]),
                            ]),
                          ),
                        );
                      },
                    ),
                  ),
              ]),
            ],
          ),
        ),
      ]),
        );
      }, // LayoutBuilder
    );
  }

  void _showIssueSheet(BuildContext context, {int? bookId}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _IssueBookSheet(
        preselectedBookId: bookId,
        onSuccess: () => setState(() => _refreshKey++),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Book issue row (member's own books)
// ─────────────────────────────────────────────────────────────────────────────

class _BookIssueRow extends StatelessWidget {
  const _BookIssueRow({
    required this.issue,
    required this.isLibrarian,
    required this.onReturned,
  });
  final Map<String, dynamic> issue;
  final bool isLibrarian;
  final VoidCallback onReturned;

  @override
  Widget build(BuildContext context) {
    final title   = (issue['book_title'] ?? issue['title'] ?? 'Book').toString();
    final author  = (issue['author'] ?? '').toString();
    final due     = (issue['due_date'] ?? '').toString();
    final status  = (issue['status'] ?? 'issued').toString();
    final fine    = (issue['fine_amount'] ?? 0);
    final issueId = issue['id'] as int?;

    Color statusColor = VSColors.teal;
    if (status == 'overdue')  statusColor = VSColors.red;
    if (status == 'returned') statusColor = VSColors.green;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: VSCard(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Container(
            width: 38, height: 50,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: statusColor.withValues(alpha: 0.2)),
            ),
            child: Icon(Icons.menu_book_outlined, color: statusColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: GoogleFonts.outfit(
              fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
            ), maxLines: 2, overflow: TextOverflow.ellipsis),
            if (author.isNotEmpty)
              Text(author, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
            if (due.isNotEmpty)
              Row(children: [
                Icon(Icons.schedule_outlined, size: 11, color: VSColors.muted),
                const SizedBox(width: 3),
                Text('Due: $due', style: GoogleFonts.outfit(
                  fontSize: 11,
                  color: status == 'overdue' ? VSColors.red : VSColors.muted,
                )),
              ]),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            VSPill(label: status.toUpperCase(), color: statusColor),
            if (fine != null && fine != 0) ...[
              const SizedBox(height: 4),
              Text('Fine: Rs.$fine', style: GoogleFonts.outfit(
                fontSize: 10, color: VSColors.red, fontWeight: FontWeight.w600)),
            ],
            if (isLibrarian && status != 'returned' && issueId != null) ...[
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () => _returnBook(context, issueId),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: VSColors.orange.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: VSColors.orange.withValues(alpha: 0.3)),
                  ),
                  child: Text('Return', style: GoogleFonts.outfit(
                    fontSize: 10, fontWeight: FontWeight.w700, color: VSColors.orange)),
                ),
              ),
            ],
          ]),
        ]),
      ),
    );
  }

  Future<void> _returnBook(BuildContext context, int issueId) async {
    try {
      final res = await VSScope.of(context).client.libraryReturnBook(issueId);
      final fine = res['data']?['fine_amount'] ?? 0;
      if (context.mounted) {
        onReturned();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(fine > 0
              ? 'Book returned. Fine: Rs.$fine'
              : 'Book returned successfully.'),
          backgroundColor: fine > 0 ? VSColors.orange : VSColors.green,
        ));
      }
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString()), backgroundColor: VSColors.red));
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Librarian issued row (from /library/issued)
// ─────────────────────────────────────────────────────────────────────────────

class _LibrarianIssueRow extends StatelessWidget {
  const _LibrarianIssueRow({required this.issue, required this.onReturned});
  final Map<String, dynamic> issue;
  final VoidCallback onReturned;

  @override
  Widget build(BuildContext context) {
    final title   = (issue['book_title'] ?? 'Book').toString();
    final member  = (issue['member_name'] ?? 'Member').toString();
    final admNo   = (issue['admission_number'] ?? '').toString();
    final due     = (issue['due_date'] ?? '').toString();
    final status  = (issue['status'] ?? 'issued').toString();
    final fine    = (issue['fine_amount'] ?? 0);
    final id      = issue['id'] as int?;
    final color   = status == 'overdue' ? VSColors.red : VSColors.teal;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: VSCard(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(Icons.menu_book_outlined, color: color, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: GoogleFonts.outfit(
              fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text),
              maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(
              [member, if (admNo.isNotEmpty) admNo].join(' · '),
              style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
            if (due.isNotEmpty)
              Text('Due: $due', style: GoogleFonts.outfit(
                fontSize: 11,
                color: status == 'overdue' ? VSColors.red : VSColors.muted)),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            VSPill(label: status.toUpperCase(), color: color),
            if (fine != null && fine != 0) ...[
              const SizedBox(height: 2),
              Text('Rs.$fine', style: GoogleFonts.outfit(
                fontSize: 10, color: VSColors.red, fontWeight: FontWeight.w600)),
            ],
            if (id != null) ...[
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () => _doReturn(context, id),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: VSColors.orange.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: VSColors.orange.withValues(alpha: 0.3)),
                  ),
                  child: Text('Return', style: GoogleFonts.outfit(
                    fontSize: 10, fontWeight: FontWeight.w700, color: VSColors.orange)),
                ),
              ),
            ],
          ]),
        ]),
      ),
    );
  }

  Future<void> _doReturn(BuildContext context, int issueId) async {
    try {
      final res = await VSScope.of(context).client.libraryReturnBook(issueId);
      final fine = res['data']?['fine_amount'] ?? 0;
      if (context.mounted) {
        onReturned();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(fine > 0 ? 'Returned. Fine: Rs.$fine' : 'Book returned.'),
          backgroundColor: fine > 0 ? VSColors.orange : VSColors.green,
        ));
      }
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString()), backgroundColor: VSColors.red));
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Issue Book bottom sheet
// ─────────────────────────────────────────────────────────────────────────────

class _IssueBookSheet extends StatefulWidget {
  const _IssueBookSheet({this.preselectedBookId, this.onSuccess});
  final int? preselectedBookId;
  final VoidCallback? onSuccess;

  @override
  State<_IssueBookSheet> createState() => _IssueBookSheetState();
}

class _IssueBookSheetState extends State<_IssueBookSheet> {
  final _bookCtrl   = TextEditingController();
  final _memberCtrl = TextEditingController();

  List _books   = [];
  List _members = [];
  bool _searchingBooks   = false;
  bool _searchingMembers = false;

  Map<String, dynamic>? _selectedBook;
  Map<String, dynamic>? _selectedMember;

  DateTime _dueDate = DateTime.now().add(const Duration(days: 14));
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.preselectedBookId != null) {
      _loadBookById(widget.preselectedBookId!);
    }
  }

  @override
  void dispose() {
    _bookCtrl.dispose(); _memberCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadBookById(int id) async {
    try {
      final res = await VSScope.of(context).client.libraryCatalog();
      final raw = res['data'];
      final list = (raw is Map ? (raw['books'] ?? []) : []) as List;
      final book = list.firstWhere((b) => b['id'] == id, orElse: () => null);
      if (book != null && mounted) {
        setState(() {
          _selectedBook = Map<String, dynamic>.from(book as Map);
          _bookCtrl.text = book['title'].toString();
        });
      }
    } catch (_) {}
  }

  Future<void> _searchBooks(String q) async {
    if (q.trim().length < 2) return;
    setState(() => _searchingBooks = true);
    try {
      final res = await VSScope.of(context).client.librarySearch(q.trim());
      final raw = res['data'];
      final list = (raw is Map ? (raw['results'] ?? []) : []) as List;
      if (mounted) setState(() { _books = list; _searchingBooks = false; });
    } catch (_) { if (mounted) setState(() => _searchingBooks = false); }
  }

  Future<void> _searchMembers(String q) async {
    if (q.trim().length < 2) return;
    setState(() => _searchingMembers = true);
    try {
      final res = await VSScope.of(context).client.students(name: q.trim());
      final raw = res['data'];
      final list = (raw is List ? raw : (raw is Map ? (raw['data'] ?? raw['students'] ?? []) : [])) as List;
      if (mounted) setState(() { _members = list; _searchingMembers = false; });
    } catch (_) { if (mounted) setState(() => _searchingMembers = false); }
  }

  Future<void> _submit() async {
    if (_selectedBook == null || _selectedMember == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Select both book and member'),
        backgroundColor: VSColors.orange));
      return;
    }
    setState(() => _saving = true);
    try {
      await VSScope.of(context).client.libraryIssueBook({
        'book_id':   _selectedBook!['id'],
        'member_id': _selectedMember!['id'],
        'due_date':  '${_dueDate.year}-${_dueDate.month.toString().padLeft(2,'0')}-${_dueDate.day.toString().padLeft(2,'0')}',
      });
      if (mounted) {
        Navigator.pop(context);
        widget.onSuccess?.call();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('${_selectedBook!['title']} issued to ${_selectedMember!['name']}'),
          backgroundColor: VSColors.green));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString()), backgroundColor: VSColors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      margin: EdgeInsets.only(bottom: bottom),
      decoration: const BoxDecoration(
        color: VSColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(
            color: VSColors.border, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 16),
          Text('Issue Book', style: GoogleFonts.outfit(
            fontSize: 18, fontWeight: FontWeight.w800, color: VSColors.text)),
          const SizedBox(height: 16),

          // Book search
          _LibLabel('Book'),
          _LibSearchField(
            ctrl: _bookCtrl, hint: 'Search book title…',
            searching: _searchingBooks,
            onChanged: _selectedBook == null ? _searchBooks : (_) {},
          ),
          if (_books.isNotEmpty && _selectedBook == null) ...[
            const SizedBox(height: 6),
            _DropList(
              items: _books,
              labelKey: 'title',
              subKey: 'author',
              onSelect: (b) => setState(() {
                _selectedBook = Map<String, dynamic>.from(b as Map);
                _bookCtrl.text = b['title'].toString();
                _books = [];
              }),
            ),
          ],
          if (_selectedBook != null) _ClearChip(
            label: _selectedBook!['title'].toString(),
            onClear: () => setState(() { _selectedBook = null; _bookCtrl.clear(); }),
          ),

          const SizedBox(height: 12),

          // Member search
          _LibLabel('Student / Member'),
          _LibSearchField(
            ctrl: _memberCtrl, hint: 'Search student name…',
            searching: _searchingMembers,
            onChanged: _selectedMember == null ? _searchMembers : (_) {},
          ),
          if (_members.isNotEmpty && _selectedMember == null) ...[
            const SizedBox(height: 6),
            _DropList(
              items: _members,
              labelKey: 'name',
              subKey: 'admission_number',
              onSelect: (m) => setState(() {
                _selectedMember = Map<String, dynamic>.from(m as Map);
                _memberCtrl.text = m['name'].toString();
                _members = [];
              }),
            ),
          ],
          if (_selectedMember != null) _ClearChip(
            label: _selectedMember!['name'].toString(),
            onClear: () => setState(() { _selectedMember = null; _memberCtrl.clear(); }),
          ),

          const SizedBox(height: 12),

          // Due date
          _LibLabel('Due Date'),
          GestureDetector(
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _dueDate,
                firstDate: DateTime.now().add(const Duration(days: 1)),
                lastDate: DateTime.now().add(const Duration(days: 365)),
              );
              if (picked != null) setState(() => _dueDate = picked);
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: VSColors.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: VSColors.border),
              ),
              child: Row(children: [
                const Icon(Icons.calendar_today_outlined, size: 16, color: VSColors.muted),
                const SizedBox(width: 8),
                Text(
                  '${_dueDate.day}/${_dueDate.month}/${_dueDate.year}',
                  style: GoogleFonts.outfit(fontSize: 13, color: VSColors.text),
                ),
              ]),
            ),
          ),

          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _saving ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: VSColors.teal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _saving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text('Issue Book', style: GoogleFonts.outfit(
                      fontSize: 14, fontWeight: FontWeight.w700)),
            ),
          ),
        ]),
      ),
    );
  }
}

// ── Small helpers ─────────────────────────────────────────────────────────────

/// Small tappable category chip in the empty-state browse row
class _CatalogChip extends StatelessWidget {
  const _CatalogChip({required this.icon, required this.label, required this.onTap});
  final String icon, label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: VSColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: VSColors.border),
        ),
        child: Column(children: [
          Text(icon, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 4),
          Text(label, style: GoogleFonts.outfit(
            fontSize: 10, fontWeight: FontWeight.w600, color: VSColors.sub)),
        ]),
      ),
    ),
  );
}

class _LibLabel extends StatelessWidget {
  const _LibLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: GoogleFonts.outfit(
      fontSize: 12, fontWeight: FontWeight.w600, color: VSColors.sub)),
  );
}

class _LibSearchField extends StatelessWidget {
  const _LibSearchField({required this.ctrl, required this.hint,
      required this.searching, required this.onChanged});
  final TextEditingController ctrl;
  final String hint;
  final bool searching;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => TextField(
    controller: ctrl,
    style: GoogleFonts.outfit(fontSize: 13, color: VSColors.text),
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.outfit(color: VSColors.muted, fontSize: 13),
      prefixIcon: const Icon(Icons.search_rounded, size: 18, color: VSColors.muted),
      suffixIcon: searching ? const Padding(padding: EdgeInsets.all(12),
          child: SizedBox(width: 14, height: 14,
            child: CircularProgressIndicator(strokeWidth: 2))) : null,
      filled: true, fillColor: VSColors.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: VSColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: VSColors.border)),
    ),
    onChanged: onChanged,
  );
}

class _DropList extends StatelessWidget {
  const _DropList({required this.items, required this.labelKey,
      required this.subKey, required this.onSelect});
  final List items;
  final String labelKey, subKey;
  final ValueChanged<dynamic> onSelect;
  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(maxHeight: 150),
    decoration: BoxDecoration(
      color: VSColors.card, borderRadius: BorderRadius.circular(10),
      border: Border.all(color: VSColors.border),
    ),
    child: ListView.builder(
      shrinkWrap: true,
      itemCount: items.length,
      itemBuilder: (_, i) {
        final item = items[i];
        return ListTile(
          dense: true,
          title: Text((item[labelKey] ?? '').toString(),
            style: GoogleFonts.outfit(fontSize: 13, color: VSColors.text)),
          subtitle: Text((item[subKey] ?? '').toString(),
            style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted)),
          onTap: () => onSelect(item),
        );
      },
    ),
  );
}

class _ClearChip extends StatelessWidget {
  const _ClearChip({required this.label, required this.onClear});
  final String label;
  final VoidCallback onClear;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onClear,
    child: Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(children: [
        const Icon(Icons.check_circle_outline_rounded, size: 13, color: VSColors.teal),
        const SizedBox(width: 4),
        Expanded(child: Text(label, style: GoogleFonts.outfit(
          fontSize: 11, color: VSColors.teal), maxLines: 1, overflow: TextOverflow.ellipsis)),
        Text(' ✕ clear', style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted)),
      ]),
    ),
  );
}
