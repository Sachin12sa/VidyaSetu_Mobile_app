import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_section_label.dart';
import 'notice_detail_screen.dart';

/// Strip HTML tags and decode basic entities so the body renders as plain text.
String _plainText(String html) {
  return html
      .replaceAll(RegExp(r'<br\s*/?>',  caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<p[^>]*>',   caseSensitive: false), '')
      .replaceAll(RegExp(r'</p>',        caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll('&amp;',  '&')
      .replaceAll('&lt;',   '<')
      .replaceAll('&gt;',   '>')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&quot;', '"')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

class NoticesScreen extends StatefulWidget {
  final String role;
  const NoticesScreen({Key? key, this.role = 'student'}) : super(key: key);

  @override
  State<NoticesScreen> createState() => _NoticesScreenState();
}

class _NoticesScreenState extends State<NoticesScreen> {
  int _tab = 0;
  final _tabs = ['All', 'School', 'Class', 'Urgent'];
  // Bump to refresh after posting
  int _refreshKey = 0;

  bool get _canPost =>
      widget.role == 'teacher' || widget.role == 'admin' || widget.role == 'principal';

  void _showPostDialog(BuildContext context) {
    final client = VSScope.of(context).client;
    final titleCtrl = TextEditingController();
    final msgCtrl   = TextEditingController();
    bool posting = false;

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
              Text('Post a Notice', style: GoogleFonts.outfit(
                fontSize: 16, fontWeight: FontWeight.w800, color: VSColors.text,
              )),
              const Spacer(),
              GestureDetector(
                onTap: () => Navigator.pop(sheetCtx),
                child: const Icon(Icons.close, color: VSColors.muted, size: 20),
              ),
            ]),
            const SizedBox(height: 16),
            Text('TITLE', style: GoogleFonts.outfit(
              fontSize: 10, fontWeight: FontWeight.w700, color: VSColors.sub, letterSpacing: 0.8,
            )),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: VSColors.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: VSColors.border),
              ),
              child: TextField(
                controller: titleCtrl,
                style: GoogleFonts.outfit(fontSize: 13, color: VSColors.text),
                decoration: InputDecoration(
                  hintText: 'Notice title…',
                  hintStyle: GoogleFonts.outfit(color: VSColors.muted, fontSize: 13),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text('MESSAGE', style: GoogleFonts.outfit(
              fontSize: 10, fontWeight: FontWeight.w700, color: VSColors.sub, letterSpacing: 0.8,
            )),
            const SizedBox(height: 6),
            Container(
              decoration: BoxDecoration(
                color: VSColors.card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: VSColors.border),
              ),
              child: TextField(
                controller: msgCtrl,
                maxLines: 4,
                style: GoogleFonts.outfit(fontSize: 13, color: VSColors.text),
                decoration: InputDecoration(
                  hintText: 'Write your notice here…',
                  hintStyle: GoogleFonts.outfit(color: VSColors.muted, fontSize: 13),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: posting ? null : () async {
                  if (titleCtrl.text.trim().isEmpty || msgCtrl.text.trim().isEmpty) return;
                  setSheet(() => posting = true);
                  try {
                    await client.postNotice(
                      title: titleCtrl.text.trim(),
                      message: msgCtrl.text.trim(),
                    );
                    if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                    if (context.mounted) {
                      setState(() => _refreshKey++);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Notice posted!'), backgroundColor: VSColors.green),
                      );
                    }
                  } catch (e) {
                    setSheet(() => posting = false);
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
                child: posting
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                    : Text('Post Notice', style: GoogleFonts.outfit(
                        fontSize: 14, fontWeight: FontWeight.w700, color: Colors.black,
                      )),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      key: ValueKey(_refreshKey),
      future: () => client.notices(),
      skeletonRows: 4,
      builder: (res) {
        final rawList = (res['data'] ?? res['notices'] ?? []) as List;
        final allNotices = rawList;

        // filter by tab
        final filtered = _tab == 0
            ? allNotices
            : allNotices.where((n) {
                final cat = (n['category'] ?? n['type'] ?? '').toString().toLowerCase();
                final sel = _tabs[_tab].toLowerCase();
                if (sel == 'urgent') return (n['is_urgent'] ?? n['urgent'] ?? false) == true;
                return cat == sel;
              }).toList();

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Header
            Row(children: [
              Expanded(child: VSSectionLabel(label: _canPost ? 'Notice Board' : 'Notices')),
              if (_canPost)
                GestureDetector(
                  onTap: () => _showPostDialog(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: VSColors.teal.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: VSColors.teal.withValues(alpha: 0.2)),
                    ),
                    child: Text('+ Post', style: GoogleFonts.outfit(
                      fontSize: 12, fontWeight: FontWeight.w700, color: VSColors.teal,
                    )),
                  ),
                ),
            ]),

            // Filter tabs
            Row(children: _tabs.asMap().entries.map((e) {
              final active = _tab == e.key;
              return GestureDetector(
                onTap: () => setState(() => _tab = e.key),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: active ? VSColors.teal.withValues(alpha: 0.15) : VSColors.card,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: active ? VSColors.teal.withValues(alpha: 0.4) : VSColors.border),
                  ),
                  child: Text(e.value, style: GoogleFonts.outfit(
                    fontSize: 12, fontWeight: FontWeight.w600,
                    color: active ? VSColors.teal : VSColors.muted,
                  )),
                ),
              );
            }).toList()),
            const SizedBox(height: 16),

            // Notices list
            if (filtered.isEmpty)
              const VSEmptyState(
                icon: Icons.campaign_outlined,
                title: 'No notices here',
                subtitle: 'Check back later for updates',
              )
            else
              ...filtered.map((n) {
                final id       = n['id'];
                final title    = (n['title'] ?? '').toString();
                final body     = _plainText((n['body'] ?? n['message'] ?? n['content'] ?? n['description'] ?? '').toString());
                final date     = (n['notice_date'] ?? n['date'] ?? n['created_at'] ?? '').toString();
                final category = (n['category'] ?? n['type'] ?? 'General').toString();
                final urgent   = (n['is_urgent'] ?? n['urgent'] ?? false) == true;

                Color noticeColor = VSColors.teal;
                String noticeIcon = '📢';
                if (urgent) { noticeColor = VSColors.orange; noticeIcon = '⚠️'; }
                else if (category.toLowerCase() == 'class') { noticeColor = VSColors.blue; noticeIcon = '📚'; }
                else if (category.toLowerCase() == 'holiday') { noticeColor = VSColors.green; noticeIcon = '🎉'; }
                else if (category.toLowerCase() == 'exam') { noticeColor = VSColors.purple; noticeIcon = '📝'; }

                return GestureDetector(
                  onTap: id != null ? () {
                    VSScope.push(context, NoticeDetailScreen(noticeId: id as int, title: title));
                  } : null,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: VSCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Container(
                            width: 32, height: 32,
                            decoration: BoxDecoration(
                              color: noticeColor.withValues(alpha: 0.13),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Center(child: Text(noticeIcon, style: const TextStyle(fontSize: 16))),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text(title, style: GoogleFonts.outfit(
                            fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
                          ))),
                          if (urgent)
                            const VSPill(label: '🔴 Urgent', color: VSColors.red),
                        ]),
                        if (body.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            body.length > 120 ? '${body.substring(0, 120)}…' : body,
                            style: GoogleFonts.outfit(fontSize: 12, color: VSColors.sub, height: 1.5),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Row(children: [
                          Text(date, style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
                          const Spacer(),
                          VSPill(label: category, color: noticeColor),
                        ]),
                      ]),
                    ),
                  ),
                );
              }),
          ]),
        );
      },
    );
  }
}
