import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';

class ChatThreadScreen extends StatefulWidget {
  const ChatThreadScreen({
    Key? key,
    required this.threadId,
    required this.title,
    this.type = 'direct',
  }) : super(key: key);

  final int threadId;
  final String title;
  final String type;

  @override
  State<ChatThreadScreen> createState() => _ChatThreadScreenState();
}

class _ChatThreadScreenState extends State<ChatThreadScreen> {
  final _msgCtrl   = TextEditingController();
  final _scrollCtrl = ScrollController();
  final List<Map<String, dynamic>> _messages = [];
  bool _loading = true;
  bool _sending = false;
  Timer? _pollTimer;
  int? _lastMsgId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMessages();
      _startPolling();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) => _poll());
  }

  Future<void> _loadMessages() async {
    try {
      final client = VSScope.of(context).client;
      final res = await client.chatMessages(widget.threadId);
      final data = res['data'] as Map<String, dynamic>? ?? {};
      final msgs = (data['messages'] ?? []) as List;
      setState(() {
        _messages.clear();
        _messages.addAll(msgs.map((m) => Map<String, dynamic>.from(m as Map)));
        // messages come newest-first; reverse for display (oldest at top)
        _messages.sort((a, b) => (a['id'] as int).compareTo(b['id'] as int));
        if (_messages.isNotEmpty) _lastMsgId = _messages.last['id'] as int;
        _loading = false;
      });
      await client.chatMarkRead(widget.threadId);
      _scrollToBottom();
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _poll() async {
    if (!mounted || _lastMsgId == null) return;
    try {
      final client = VSScope.of(context).client;
      // Fetch anything newer than last known message
      final res = await client.chatMessages(widget.threadId);
      final data = res['data'] as Map<String, dynamic>? ?? {};
      final msgs = (data['messages'] ?? []) as List;
      final sorted = msgs.map((m) => Map<String, dynamic>.from(m as Map)).toList()
        ..sort((a, b) => (a['id'] as int).compareTo(b['id'] as int));
      final newMsgs = sorted.where((m) => (m['id'] as int) > (_lastMsgId ?? 0)).toList();
      if (newMsgs.isNotEmpty && mounted) {
        setState(() {
          _messages.addAll(newMsgs);
          _lastMsgId = _messages.last['id'] as int;
        });
        await client.chatMarkRead(widget.threadId);
        _scrollToBottom();
      }
    } catch (_) {}
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _msgCtrl.clear();
    try {
      final client = VSScope.of(context).client;
      final res = await client.chatSend(widget.threadId, text);
      final msg = Map<String, dynamic>.from((res['data'] ?? res) as Map);
      setState(() {
        _messages.add(msg);
        _lastMsgId = msg['id'] as int;
        _sending = false;
      });
      _scrollToBottom();
    } catch (e) {
      setState(() => _sending = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VSColors.surface,
      appBar: AppBar(
        backgroundColor: VSColors.card,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 18, color: VSColors.text),
          onPressed: () => Navigator.pop(context),
        ),
        title: Row(children: [
          Container(
            width: 34, height: 34,
            decoration: BoxDecoration(
              color: widget.type == 'direct'
                  ? VSColors.teal.withValues(alpha: 0.15)
                  : VSColors.blue.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              widget.type == 'direct' ? Icons.person_outline : Icons.group_outlined,
              size: 18,
              color: widget.type == 'direct' ? VSColors.teal : VSColors.blue,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(widget.title, style: GoogleFonts.outfit(
            fontSize: 15, fontWeight: FontWeight.w700, color: VSColors.text,
          ))),
        ]),
      ),
      body: Column(children: [
        // Messages area
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: VSColors.teal))
              : _messages.isEmpty
                  ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Icon(Icons.chat_bubble_outline, size: 48, color: VSColors.muted),
                      const SizedBox(height: 12),
                      Text('Say hello! 👋', style: GoogleFonts.outfit(
                        fontSize: 14, color: VSColors.muted,
                      )),
                    ]))
                  : ListView.builder(
                      controller: _scrollCtrl,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      itemCount: _messages.length,
                      itemBuilder: (ctx, i) {
                        final msg  = _messages[i];
                        final mine = msg['is_mine'] == true;
                        final prev = i > 0 ? _messages[i - 1] : null;
                        final showSender = !mine && widget.type != 'direct' &&
                            (prev == null || prev['sender_id'] != msg['sender_id']);
                        final time = _formatTime((msg['time'] ?? '').toString());
                        return _MessageBubble(
                          message: (msg['message'] ?? '').toString(),
                          isMine: mine,
                          senderName: showSender
                              ? (msg['sender_name'] ?? '').toString()
                              : null,
                          time: time,
                        );
                      },
                    ),
        ),

        // Input bar
        Container(
          padding: EdgeInsets.only(
            left: 16, right: 8, top: 10,
            bottom: MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          decoration: const BoxDecoration(
            color: VSColors.card,
            border: Border(top: BorderSide(color: VSColors.border)),
          ),
          child: Row(children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: VSColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: VSColors.border),
                ),
                child: TextField(
                  controller: _msgCtrl,
                  maxLines: 4,
                  minLines: 1,
                  textCapitalization: TextCapitalization.sentences,
                  style: GoogleFonts.outfit(fontSize: 14, color: VSColors.text),
                  decoration: InputDecoration(
                    hintText: 'Type a message...',
                    hintStyle: GoogleFonts.outfit(fontSize: 14, color: VSColors.muted),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    border: InputBorder.none,
                  ),
                  onSubmitted: (_) => _send(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: _send,
              child: Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: _sending ? VSColors.muted : VSColors.teal,
                  shape: BoxShape.circle,
                ),
                child: _sending
                    ? const SizedBox(
                        width: 18, height: 18,
                        child: Padding(
                          padding: EdgeInsets.all(11),
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        ),
                      )
                    : const Icon(Icons.send_rounded, size: 20, color: Colors.white),
              ),
            ),
          ]),
        ),
      ]),
    );
  }

  String _formatTime(String iso) {
    if (iso.isEmpty) return '';
    try {
      final dt = DateTime.parse(iso).toLocal();
      final h  = dt.hour.toString().padLeft(2, '0');
      final m  = dt.minute.toString().padLeft(2, '0');
      return '$h:$m';
    } catch (_) {
      return '';
    }
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.isMine,
    required this.time,
    this.senderName,
  });

  final String message;
  final bool isMine;
  final String time;
  final String? senderName;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: 6,
        left:  isMine ? 60 : 0,
        right: isMine ? 0  : 60,
      ),
      child: Column(
        crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          if (senderName != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 2, left: 4),
              child: Text(senderName!, style: GoogleFonts.outfit(
                fontSize: 10, color: VSColors.teal, fontWeight: FontWeight.w700,
              )),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: isMine
                  ? VSColors.teal
                  : VSColors.card,
              borderRadius: BorderRadius.only(
                topLeft:     const Radius.circular(16),
                topRight:    const Radius.circular(16),
                bottomLeft:  isMine ? const Radius.circular(16) : const Radius.circular(4),
                bottomRight: isMine ? const Radius.circular(4) : const Radius.circular(16),
              ),
              border: isMine ? null : Border.all(color: VSColors.border),
            ),
            child: Column(
              crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Text(message, style: GoogleFonts.outfit(
                  fontSize: 14,
                  color: isMine ? Colors.black87 : VSColors.text,
                  height: 1.4,
                )),
                const SizedBox(height: 4),
                Text(time, style: GoogleFonts.outfit(
                  fontSize: 9,
                  color: isMine ? Colors.black54 : VSColors.muted,
                )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
