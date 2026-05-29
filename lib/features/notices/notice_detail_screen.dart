import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';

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

class NoticeDetailScreen extends StatelessWidget {
  const NoticeDetailScreen({
    Key? key,
    required this.noticeId,
    this.title,
    this.previewData,
  }) : super(key: key);
  final int noticeId;
  /// Optional title shown in AppBar while the detail is loading
  final String? title;
  /// Optional: pass pre-loaded summary data to show immediately while detail loads
  final Map<String, dynamic>? previewData;

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return Scaffold(
      backgroundColor: VSColors.bg,
      appBar: AppBar(
        backgroundColor: VSColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: VSColors.text),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(title ?? 'Notice', style: GoogleFonts.outfit(
          fontSize: 16, fontWeight: FontWeight.w700, color: VSColors.text,
        )),
        centerTitle: false,
      ),
      body: VSFutureScreen<Map<String, dynamic>>(
        future: () => client.noticeDetail(noticeId),
        skeletonRows: 4,
        builder: (res) {
          final notice = (res['data'] ?? res) as Map<String, dynamic>;
          return _NoticeDetailBody(notice: notice);
        },
      ),
    );
  }
}

class _NoticeDetailBody extends StatelessWidget {
  const _NoticeDetailBody({required this.notice});
  final Map<String, dynamic> notice;

  Color _catColor(String? cat) {
    switch (cat?.toLowerCase()) {
      case 'urgent':    return VSColors.red;
      case 'academic':  return VSColors.blue;
      case 'finance':   return VSColors.green;
      case 'general':   return VSColors.teal;
      default:          return VSColors.sub;
    }
  }

  @override
  Widget build(BuildContext context) {
    final title    = notice['title'] ?? 'Notice';
    final body     = _plainText((notice['body'] ?? notice['content'] ?? notice['description'] ?? '').toString());
    final category = notice['category'] ?? notice['type'] ?? 'general';
    final date     = notice['published_at'] ?? notice['created_at'] ?? '';
    final author   = notice['author'] ?? notice['created_by'] ?? '';
    final catColor = _catColor(category);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // Category + date row
        Row(children: [
          VSPill(label: category.toUpperCase(), color: catColor),
          const Spacer(),
          Text(date, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted)),
        ]),
        const SizedBox(height: 14),

        // Title
        Text(title, style: GoogleFonts.outfit(
          fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
          textStyle: const TextStyle(height: 1.3),
        )),
        const SizedBox(height: 8),

        // Author
        if (author.isNotEmpty) ...[
          Row(children: [
            const Icon(Icons.person_outline, size: 13, color: VSColors.muted),
            const SizedBox(width: 4),
            Text(author.toString(), style: GoogleFonts.outfit(fontSize: 12, color: VSColors.muted)),
          ]),
          const SizedBox(height: 16),
        ],

        // Divider
        Container(height: 1, color: VSColors.border),
        const SizedBox(height: 16),

        // Body
        if (body.toString().isNotEmpty)
          Text(body.toString(), style: GoogleFonts.outfit(
            fontSize: 14, color: VSColors.sub,
            textStyle: const TextStyle(height: 1.7),
          ))
        else
          const VSEmptyState(
            icon: Icons.article_outlined,
            title: 'No content',
            subtitle: 'This notice has no body text',
          ),

        const SizedBox(height: 32),
      ]),
    );
  }
}
