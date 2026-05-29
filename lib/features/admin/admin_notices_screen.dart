import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_section_label.dart';

/// Strip HTML tags for plain-text rendering.
String _plain(String html) => html
    .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
    .replaceAll(RegExp(r'<[^>]+>'), '')
    .replaceAll('&amp;', '&').replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>').replaceAll('&nbsp;', ' ')
    .replaceAll('&quot;', '"')
    .replaceAll(RegExp(r'\n{3,}'), '\n\n')
    .trim();

// ─── colour / emoji helpers ───────────────────────────────────────────────────
Color _noticeColor(String cat, bool urgent) {
  if (urgent) return VSColors.red;
  switch (cat.toLowerCase()) {
    case 'class':   return VSColors.orange;
    case 'holiday': return VSColors.green;
    case 'exam':    return VSColors.purple;
    case 'school':  return VSColors.blue;
    default:        return VSColors.teal;
  }
}

String _noticeEmoji(String cat, bool urgent) {
  if (urgent) return '⚠️';
  switch (cat.toLowerCase()) {
    case 'class':   return '📚';
    case 'holiday': return '🎉';
    case 'exam':    return '📝';
    case 'school':  return '🏫';
    default:        return '📢';
  }
}

/// Admin notice board — list, publish (with recipient targeting), delete, detail modal.
class AdminNoticesScreen extends StatefulWidget {
  const AdminNoticesScreen({Key? key}) : super(key: key);

  @override
  State<AdminNoticesScreen> createState() => _AdminNoticesScreenState();
}

class _AdminNoticesScreenState extends State<AdminNoticesScreen> {
  int        _refreshKey = 0;
  String     _filter     = 'all';
  final Set<int> _deleting = {};

  // ── filter chips ──────────────────────────────────────────────────────────
  static const _filters = [
    ('all',     'All',     '📢', VSColors.teal),
    ('school',  'School',  '🏫', VSColors.blue),
    ('class',   'Class',   '📚', VSColors.orange),
    ('urgent',  'Urgent',  '⚠️', VSColors.red),
    ('holiday', 'Holiday', '🎉', VSColors.green),
    ('exam',    'Exam',    '📝', VSColors.purple),
  ];

  void _refresh() => setState(() => _refreshKey++);

  // ── delete notice ─────────────────────────────────────────────────────────
  Future<void> _delete(int id) async {
    final client = VSScope.of(context).client;
    if (_deleting.contains(id)) return;

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: VSColors.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Delete Notice?',
            style: GoogleFonts.outfit(
                fontWeight: FontWeight.w700, color: VSColors.text)),
        content: Text('This notice will be permanently removed.',
            style: GoogleFonts.outfit(fontSize: 13, color: VSColors.sub)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel',
                style: GoogleFonts.outfit(color: VSColors.muted)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Delete',
                style: GoogleFonts.outfit(
                    color: VSColors.red, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    setState(() => _deleting.add(id));
    try {
      await client.deleteNotice(id);
      if (mounted) {
        setState(() { _deleting.remove(id); _refreshKey++; });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Notice deleted'),
          backgroundColor: VSColors.red,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _deleting.remove(id));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed: $e'),
          behavior: SnackBarBehavior.floating,
        ));
      }
    }
  }

  // ── notice detail modal ───────────────────────────────────────────────────
  void _showDetail(Map<String, dynamic> n) {
    final title   = (n['title']   ?? '').toString();
    final body    = _plain((n['body'] ?? n['message'] ?? n['content'] ?? n['description'] ?? '').toString());
    final date    = (n['notice_date'] ?? n['date'] ?? n['created_at'] ?? '').toString();
    final cat     = (n['category'] ?? n['type'] ?? 'General').toString();
    final urgent  = (n['is_urgent'] ?? n['urgent'] ?? false) == true;
    final target  = (n['target'] ?? n['audience'] ?? 'all').toString();
    final id      = n['id'] as int?;
    final color   = _noticeColor(cat, urgent);
    final emoji   = _noticeEmoji(cat, urgent);
    final shortDate = date.length > 10 ? date.substring(0, 10) : date;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: VSColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        minChildSize: 0.35,
        maxChildSize: 0.92,
        builder: (_, ctrl) => SingleChildScrollView(
          controller: ctrl,
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: VSColors.border,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // Icon + title
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  width: 48, height: 48,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Center(
                      child: Text(emoji,
                          style: const TextStyle(fontSize: 22))),
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title,
                      style: GoogleFonts.outfit(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: VSColors.text,
                      )),
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 4, children: [
                    _Tag(cat, color),
                    if (urgent) _Tag('🔴 Urgent', VSColors.red),
                    if (target.isNotEmpty && target != 'all')
                      _Tag('→ $target', VSColors.muted),
                  ]),
                ])),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(Icons.close, color: VSColors.muted, size: 20),
                ),
              ]),
              const SizedBox(height: 14),

              // Date row
              Row(children: [
                const Icon(Icons.calendar_today_outlined,
                    size: 13, color: VSColors.muted),
                const SizedBox(width: 6),
                Text(shortDate,
                    style: GoogleFonts.outfit(
                        fontSize: 12, color: VSColors.muted)),
              ]),
              const SizedBox(height: 16),
              const Divider(height: 1, color: VSColors.border),
              const SizedBox(height: 16),

              // Full body
              if (body.isNotEmpty)
                Text(body,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      color: VSColors.sub,
                      height: 1.65,
                    ))
              else
                Text('No message content.',
                    style: GoogleFonts.outfit(
                        fontSize: 13, color: VSColors.muted)),

              const SizedBox(height: 24),

              // Delete button
              if (id != null)
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      _delete(id);
                    },
                    icon: const Icon(Icons.delete_outline,
                        color: VSColors.red, size: 16),
                    label: Text('Delete Notice',
                        style: GoogleFonts.outfit(
                            color: VSColors.red,
                            fontWeight: FontWeight.w600)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: VSColors.red),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ── post notice sheet ─────────────────────────────────────────────────────
  void _showPostSheet() {
    final client    = VSScope.of(context).client;
    final titleCtrl = TextEditingController();
    final msgCtrl   = TextEditingController();
    String category  = 'school';
    Set<String> targets = {'all'};   // selected audience
    bool isUrgent    = false;
    bool posting     = false;

    const cats = [
      ('school',  'School'),
      ('class',   'Class'),
      ('holiday', 'Holiday'),
      ('exam',    'Exam'),
      ('general', 'General'),
    ];

    // Audience options
    const audiences = [
      ('all',      'Everyone',  VSColors.teal),
      ('students', 'Students',  VSColors.blue),
      ('parents',  'Parents',   VSColors.green),
      ('teachers', 'Teachers',  VSColors.orange),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: VSColors.surface,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheet) {
          void toggleAudience(String val) {
            setSheet(() {
              if (val == 'all') {
                targets = {'all'};
              } else {
                targets.remove('all');
                if (targets.contains(val)) {
                  targets.remove(val);
                  if (targets.isEmpty) targets = {'all'};
                } else {
                  targets.add(val);
                }
              }
            });
          }

          return Padding(
            padding: EdgeInsets.only(
              left: 20, right: 20, top: 16,
              bottom: MediaQuery.of(sheetCtx).viewInsets.bottom + 28,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Drag handle
                  Center(
                    child: Container(
                      width: 40, height: 4,
                      decoration: BoxDecoration(
                        color: VSColors.border,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Header ──────────────────────────────────────
                  Row(children: [
                    Container(
                      width: 40, height: 40,
                      decoration: BoxDecoration(
                        color: VSColors.teal.withValues(alpha: 0.13),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.campaign_outlined,
                          color: VSColors.teal, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                      Text('Post a Notice',
                          style: GoogleFonts.outfit(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: VSColors.text)),
                      Text('Publish to your school instantly',
                          style: GoogleFonts.outfit(
                              fontSize: 11, color: VSColors.sub)),
                    ])),
                    GestureDetector(
                      onTap: () => Navigator.pop(sheetCtx),
                      child: const Icon(Icons.close,
                          color: VSColors.muted, size: 20),
                    ),
                  ]),
                  const SizedBox(height: 18),

                  // ── Title ────────────────────────────────────────
                  _Label('Title *'),
                  const SizedBox(height: 6),
                  _Field(ctrl: titleCtrl, hint: 'e.g. Holiday Notice – Dashain'),
                  const SizedBox(height: 12),

                  // ── Message ──────────────────────────────────────
                  _Label('Message *'),
                  const SizedBox(height: 6),
                  _Field(ctrl: msgCtrl,
                      hint: 'Write the full notice here…', maxLines: 4),
                  const SizedBox(height: 14),

                  // ── Send To (audience) ───────────────────────────
                  _Label('Send To'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8, runSpacing: 6,
                    children: audiences.map(
                      ((String, String, Color) a) {
                        final active = targets.contains(a.$1);
                        return GestureDetector(
                          onTap: () => toggleAudience(a.$1),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 130),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: active
                                  ? a.$3.withValues(alpha: 0.14)
                                  : VSColors.card,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(
                                color: active
                                    ? a.$3.withValues(alpha: 0.4)
                                    : VSColors.border,
                              ),
                            ),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              if (active)
                                Padding(
                                  padding: const EdgeInsets.only(right: 5),
                                  child: Icon(Icons.check_circle,
                                      size: 12, color: a.$3),
                                ),
                              Text(a.$2,
                                  style: GoogleFonts.outfit(
                                    fontSize: 12.5,
                                    fontWeight: active
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                    color: active ? a.$3 : VSColors.muted,
                                  )),
                            ]),
                          ),
                        );
                      },
                    ).toList(),
                  ),
                  const SizedBox(height: 14),

                  // ── Category ─────────────────────────────────────
                  _Label('Category'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8, runSpacing: 6,
                    children: cats.map(((String, String) c) {
                      final active = category == c.$1;
                      return GestureDetector(
                        onTap: () => setSheet(() => category = c.$1),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 130),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 13, vertical: 7),
                          decoration: BoxDecoration(
                            color: active
                                ? VSColors.teal.withValues(alpha: 0.13)
                                : VSColors.card,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(
                              color: active
                                  ? VSColors.teal.withValues(alpha: 0.4)
                                  : VSColors.border,
                            ),
                          ),
                          child: Text(c.$2,
                              style: GoogleFonts.outfit(
                                fontSize: 12,
                                fontWeight: active
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                                color: active ? VSColors.teal : VSColors.muted,
                              )),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  // ── Urgent toggle ─────────────────────────────────
                  GestureDetector(
                    onTap: () => setSheet(() => isUrgent = !isUrgent),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        color: isUrgent
                            ? VSColors.orange.withValues(alpha: 0.09)
                            : VSColors.card,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: isUrgent
                              ? VSColors.orange.withValues(alpha: 0.35)
                              : VSColors.border,
                        ),
                      ),
                      child: Row(children: [
                        Icon(
                          isUrgent
                              ? Icons.warning_amber_rounded
                              : Icons.info_outline,
                          color: isUrgent ? VSColors.orange : VSColors.muted,
                          size: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text('Mark as Urgent',
                              style: GoogleFonts.outfit(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: isUrgent ? VSColors.orange : VSColors.text,
                              )),
                          Text('Shows ⚠️ badge on the notice card',
                              style: GoogleFonts.outfit(
                                  fontSize: 10, color: VSColors.sub)),
                        ])),
                        _TogglePill(active: isUrgent, color: VSColors.orange),
                      ]),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Publish button ───────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: posting
                          ? null
                          : () async {
                              if (titleCtrl.text.trim().isEmpty ||
                                  msgCtrl.text.trim().isEmpty) {
                                ScaffoldMessenger.of(sheetCtx).showSnackBar(
                                  const SnackBar(content: Text(
                                      'Title and message are required')),
                                );
                                return;
                              }
                              setSheet(() => posting = true);
                              try {
                                final targetStr = targets.contains('all')
                                    ? 'all'
                                    : targets.join(',');
                                await client.postNotice(
                                  title:    titleCtrl.text.trim(),
                                  message:  msgCtrl.text.trim(),
                                  category: category,
                                  isUrgent: isUrgent,
                                  target:   targetStr,
                                );
                                if (sheetCtx.mounted) {
                                  Navigator.pop(sheetCtx);
                                }
                                if (context.mounted) {
                                  _refresh();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                          '📢 Notice published to ${targets.contains('all') ? 'everyone' : targets.join(', ')}!'),
                                      backgroundColor: VSColors.teal,
                                      behavior: SnackBarBehavior.floating,
                                    ),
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
                        disabledBackgroundColor:
                            VSColors.teal.withValues(alpha: 0.4),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                      ),
                      child: posting
                          ? const SizedBox(width: 18, height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.black))
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.campaign,
                                    color: Colors.black, size: 18),
                                const SizedBox(width: 6),
                                Text('Publish Notice',
                                    style: GoogleFonts.outfit(
                                        fontWeight: FontWeight.w800,
                                        color: Colors.black,
                                        fontSize: 15)),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── main build ────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Header
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(child: VSSectionLabel(label: 'NOTICE BOARD')),
            GestureDetector(
              onTap: _showPostSheet,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: VSColors.teal.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: VSColors.teal.withValues(alpha: 0.25)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.add_rounded,
                      color: VSColors.teal, size: 15),
                  const SizedBox(width: 4),
                  Text('Post Notice',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: VSColors.teal,
                      )),
                ]),
              ),
            ),
          ]),
          const SizedBox(height: 12),

          // Category filter chips
          SizedBox(
            height: 32,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final (val, label, emoji, color) = _filters[i];
                final active = _filter == val;
                return GestureDetector(
                  onTap: () => setState(() => _filter = val),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: active
                          ? color.withValues(alpha: 0.13)
                          : VSColors.card,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: active
                            ? color.withValues(alpha: 0.4)
                            : VSColors.border,
                      ),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Text(emoji, style: const TextStyle(fontSize: 11)),
                      const SizedBox(width: 4),
                      Text(label,
                          style: GoogleFonts.outfit(
                            fontSize: 11.5,
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w400,
                            color: active ? color : VSColors.muted,
                          )),
                    ]),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ]),
      ),

      // Notices list
      Expanded(
        child: VSFutureScreen<Map<String, dynamic>>(
          key: ValueKey(_refreshKey),
          future: () => VSScope.of(context).client.notices(),
          skeletonRows: 5,
          builder: (res) {
            final raw = res['data'] ?? res['notices'] ?? res;
            final all = (raw is List ? raw : []) as List;

            final filtered = _filter == 'all'
                ? all
                : all.where((n) {
                    if (_filter == 'urgent') {
                      return (n['is_urgent'] ?? n['urgent'] ?? false) == true;
                    }
                    return (n['category'] ?? n['type'] ?? '')
                            .toString()
                            .toLowerCase() ==
                        _filter;
                  }).toList();

            if (filtered.isEmpty) {
              return VSEmptyState(
                icon: Icons.campaign_outlined,
                title: _filter == 'all'
                    ? 'No notices yet'
                    : 'No ${_filter} notices',
                subtitle: 'Tap "Post Notice" to publish your first notice',
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              itemCount: filtered.length,
              itemBuilder: (_, i) {
                final n    = filtered[i] as Map<String, dynamic>;
                final id   = n['id'] as int?;
                final title= (n['title'] ?? '').toString();
                final body = _plain((n['body'] ?? n['message'] ??
                        n['content'] ?? n['description'] ?? '')
                    .toString());
                final date = (n['notice_date'] ?? n['date'] ??
                        n['created_at'] ?? '')
                    .toString();
                final cat  = (n['category'] ?? n['type'] ?? 'General')
                    .toString();
                final urgent = (n['is_urgent'] ?? n['urgent'] ?? false) == true;
                final target = (n['target'] ?? n['audience'] ?? '').toString();
                final isDeleting = id != null && _deleting.contains(id);
                final color = _noticeColor(cat, urgent);
                final emoji = _noticeEmoji(cat, urgent);
                final shortDate = date.length > 10 ? date.substring(0, 10) : date;

                return GestureDetector(
                  onTap: () => _showDetail(n),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      decoration: BoxDecoration(
                        color: VSColors.card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: urgent
                              ? VSColors.red.withValues(alpha: 0.22)
                              : VSColors.border,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Top strip
                          Container(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: 0.07),
                              borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(13)),
                            ),
                            child: Row(children: [
                              Container(
                                width: 34, height: 34,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Center(child: Text(emoji,
                                    style: const TextStyle(fontSize: 17))),
                              ),
                              const SizedBox(width: 10),
                              Expanded(child: Text(title,
                                  style: GoogleFonts.outfit(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: VSColors.text,
                                  ))),
                              // Delete button
                              if (id != null)
                                GestureDetector(
                                  onTap: isDeleting
                                      ? null
                                      : () => _delete(id),
                                  child: Container(
                                    width: 30, height: 30,
                                    decoration: BoxDecoration(
                                      color: VSColors.red
                                          .withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: isDeleting
                                        ? const Padding(
                                            padding: EdgeInsets.all(7),
                                            child: CircularProgressIndicator(
                                                strokeWidth: 1.5,
                                                color: VSColors.red),
                                          )
                                        : const Icon(Icons.delete_outline,
                                            size: 15, color: VSColors.red),
                                  ),
                                ),
                            ]),
                          ),

                          // ── Body
                          Padding(
                            padding:
                                const EdgeInsets.fromLTRB(12, 10, 12, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (body.isNotEmpty) ...[
                                  Text(
                                    body.length > 120
                                        ? '${body.substring(0, 120)}…'
                                        : body,
                                    style: GoogleFonts.outfit(
                                      fontSize: 12,
                                      color: VSColors.sub,
                                      height: 1.5,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                ],
                                Row(children: [
                                  const Icon(Icons.calendar_today_outlined,
                                      size: 11, color: VSColors.muted),
                                  const SizedBox(width: 4),
                                  Text(shortDate,
                                      style: GoogleFonts.outfit(
                                          fontSize: 10,
                                          color: VSColors.muted)),
                                  const Spacer(),
                                  // Audience tag
                                  if (target.isNotEmpty && target != 'null')
                                    _Tag(
                                      target == 'all'
                                          ? '👥 Everyone'
                                          : '→ $target',
                                      target == 'all'
                                          ? VSColors.teal
                                          : VSColors.blue,
                                    ),
                                  const SizedBox(width: 6),
                                  // Category tag
                                  _Tag(cat, color),
                                  if (urgent) ...[
                                    const SizedBox(width: 6),
                                    _Tag('⚠️ Urgent', VSColors.red),
                                  ],
                                ]),
                                // Tap hint
                                const SizedBox(height: 6),
                                Row(children: [
                                  const Spacer(),
                                  Text('Tap to read full notice →',
                                      style: GoogleFonts.outfit(
                                          fontSize: 10,
                                          color: VSColors.muted)),
                                ]),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

class _Tag extends StatelessWidget {
  const _Tag(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Text(label,
            style: GoogleFonts.outfit(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color,
            )),
      );
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text,
      style: GoogleFonts.outfit(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: VSColors.sub,
          letterSpacing: 0.4));
}

class _Field extends StatelessWidget {
  const _Field({required this.ctrl, required this.hint, this.maxLines = 1});
  final TextEditingController ctrl;
  final String hint;
  final int maxLines;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: VSColors.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: VSColors.border),
        ),
        child: TextField(
          controller: ctrl,
          maxLines: maxLines,
          style: GoogleFonts.outfit(fontSize: 13, color: VSColors.text),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.outfit(
                color: VSColors.muted, fontSize: 12),
            border: InputBorder.none,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          ),
        ),
      );
}

class _TogglePill extends StatelessWidget {
  const _TogglePill({required this.active, required this.color});
  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 42, height: 23,
        decoration: BoxDecoration(
          color: active ? color : VSColors.muted.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: AnimatedAlign(
          alignment: active ? Alignment.centerRight : Alignment.centerLeft,
          duration: const Duration(milliseconds: 150),
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Container(
              width: 19, height: 19,
              decoration: const BoxDecoration(
                  color: Colors.white, shape: BoxShape.circle),
            ),
          ),
        ),
      );
}
