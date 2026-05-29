import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_section_label.dart';
import 'chat_thread_screen.dart';
import 'new_chat_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({Key? key}) : super(key: key);

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  int _refreshKey = 0;

  void _refresh() => setState(() => _refreshKey++);

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: VSSectionLabel(label: 'Messages')),
          GestureDetector(
            onTap: () async {
              await VSScope.push(context, const NewChatScreen());
              _refresh();
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: VSColors.teal.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.edit_outlined, size: 18, color: VSColors.teal),
            ),
          ),
        ]),
        const SizedBox(height: 4),
        Expanded(
          child: VSFutureScreen<Map<String, dynamic>>(
            key: ValueKey(_refreshKey),
            future: () => client.chatThreads(),
            skeletonRows: 5,
            builder: (res) {
              final rawData = res['data'];
              final threads = (rawData is List
                  ? rawData
                  : (rawData is Map ? (rawData['threads'] ?? rawData['data'] ?? []) : [])) as List;

              if (threads.isEmpty) {
                return const Center(
                  child: VSEmptyState(
                    icon: Icons.chat_bubble_outline,
                    title: 'No conversations yet',
                    subtitle: 'Tap the pencil icon to start a new chat',
                  ),
                );
              }

              return ListView.separated(
                padding: EdgeInsets.zero,
                itemCount: threads.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (ctx, i) {
                  final t = threads[i] as Map;
                  return _ThreadTile(
                    thread: t,
                    onTap: () async {
                      await VSScope.push(ctx, ChatThreadScreen(
                        threadId: t['id'] as int,
                        title: (t['name'] ?? 'Chat').toString(),
                        type: (t['type'] ?? 'direct').toString(),
                      ));
                      _refresh();
                    },
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _ThreadTile extends StatelessWidget {
  const _ThreadTile({required this.thread, required this.onTap});
  final Map thread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final name       = (thread['name'] ?? 'Chat').toString();
    final type       = (thread['type'] ?? 'direct').toString();
    final unread     = (thread['unread_count'] ?? 0) as int;
    final lastMsg    = thread['last_message'] as Map?;
    final lastText   = lastMsg != null ? (lastMsg['text'] ?? '').toString() : '';
    final lastTime   = lastMsg != null ? _formatTime((lastMsg['time'] ?? '').toString()) : '';
    final isGroup    = type != 'direct';

    final initials = name.trim().split(' ').take(2)
        .map((w) => w.isNotEmpty ? w[0] : '').join().toUpperCase();

    return GestureDetector(
      onTap: onTap,
      child: VSCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Stack(children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(
                color: isGroup
                    ? VSColors.blue.withValues(alpha: 0.15)
                    : VSColors.teal.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: isGroup
                  ? Icon(Icons.group_outlined,
                      size: 22,
                      color: isGroup ? VSColors.blue : VSColors.teal)
                  : Text(initials, style: GoogleFonts.outfit(
                      fontSize: 16, fontWeight: FontWeight.w800,
                      color: VSColors.teal,
                    )),
            ),
            if (unread > 0)
              Positioned(
                right: 0, top: 0,
                child: Container(
                  width: 16, height: 16,
                  decoration: const BoxDecoration(
                    color: VSColors.red,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    unread > 9 ? '9+' : unread.toString(),
                    style: GoogleFonts.outfit(
                      fontSize: 8, fontWeight: FontWeight.w800, color: Colors.white,
                    ),
                  ),
                ),
              ),
          ]),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: GoogleFonts.outfit(
              fontSize: 14, fontWeight: unread > 0 ? FontWeight.w700 : FontWeight.w600,
              color: VSColors.text,
            )),
            if (lastText.isNotEmpty)
              Text(
                lastText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.outfit(
                  fontSize: 12,
                  color: unread > 0 ? VSColors.text : VSColors.muted,
                  fontWeight: unread > 0 ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
          ])),
          const SizedBox(width: 8),
          Text(lastTime, style: GoogleFonts.outfit(
            fontSize: 10,
            color: unread > 0 ? VSColors.teal : VSColors.muted,
            fontWeight: unread > 0 ? FontWeight.w700 : FontWeight.w400,
          )),
        ]),
      ),
    );
  }

  String _formatTime(String iso) {
    if (iso.isEmpty) return '';
    try {
      final dt = DateTime.parse(iso).toLocal();
      final now = DateTime.now();
      final diff = now.difference(dt);
      if (diff.inMinutes < 1) return 'now';
      if (diff.inHours < 1) return '${diff.inMinutes}m';
      if (diff.inDays < 1) return '${diff.inHours}h';
      if (diff.inDays < 7) return '${diff.inDays}d';
      return '${dt.day}/${dt.month}';
    } catch (_) {
      return '';
    }
  }
}
