import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import 'chat_thread_screen.dart';

class NewChatScreen extends StatefulWidget {
  const NewChatScreen({Key? key}) : super(key: key);

  @override
  State<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends State<NewChatScreen> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _users = [];
  bool _loading = false;
  String _lastQuery = '';

  @override
  void initState() {
    super.initState();
    _loadUsers('');
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadUsers(String q) async {
    if (_loading && q == _lastQuery) return;
    setState(() { _loading = true; _lastQuery = q; });
    try {
      final client = VSScope.of(context).client;
      final res = await client.chatUsers(q: q.isNotEmpty ? q : null);
      final raw = res['data'];
      final list = (raw is List
          ? raw
          : (raw is Map ? (raw['users'] ?? raw['data'] ?? []) : [])) as List;
      if (mounted) {
        setState(() {
          _users = list.map((u) => Map<String, dynamic>.from(u as Map)).toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _startChat(Map<String, dynamic> u) async {
    final client = VSScope.of(context).client;
    try {
      final res = await client.chatCreateThread({'user_id': u['id']});
      final data = (res['data'] ?? res) as Map;
      final threadId = data['thread_id'] as int?;
      final name     = (data['name'] ?? u['name'] ?? 'Chat').toString();
      if (threadId != null && mounted) {
        await Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => ChatThreadScreen(
            threadId: threadId,
            title: name,
            type: 'direct',
          )),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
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
        title: Text('New Chat', style: GoogleFonts.outfit(
          fontSize: 16, fontWeight: FontWeight.w700, color: VSColors.text,
        )),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: Container(
            decoration: BoxDecoration(
              color: VSColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: VSColors.border),
            ),
            child: Row(children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Icon(Icons.search, size: 18, color: VSColors.muted),
              ),
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  style: GoogleFonts.outfit(fontSize: 14, color: VSColors.text),
                  decoration: InputDecoration(
                    hintText: 'Search by name...',
                    hintStyle: GoogleFonts.outfit(color: VSColors.muted, fontSize: 14),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  onChanged: (v) {
                    Future.delayed(const Duration(milliseconds: 300), () {
                      if (_searchCtrl.text == v) _loadUsers(v);
                    });
                  },
                ),
              ),
            ]),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: VSColors.teal))
              : _users.isEmpty
                  ? const Center(child: Text('No users found', style: TextStyle(color: VSColors.muted)))
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _users.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (ctx, i) {
                        final u    = _users[i];
                        final name = (u['name'] ?? 'User').toString();
                        final role = (u['role_label'] ?? '').toString();
                        final initials = name.trim().split(' ').take(2)
                            .map((w) => w.isNotEmpty ? w[0] : '').join().toUpperCase();
                        final color = _roleColor(u['user_type'] as int? ?? 0);
                        return GestureDetector(
                          onTap: () => _startChat(u),
                          child: VSCard(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Row(children: [
                              Container(
                                width: 42, height: 42,
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                alignment: Alignment.center,
                                child: Text(initials, style: GoogleFonts.outfit(
                                  fontSize: 15, fontWeight: FontWeight.w800, color: color,
                                )),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(name, style: GoogleFonts.outfit(
                                  fontSize: 14, fontWeight: FontWeight.w600, color: VSColors.text,
                                )),
                                Text(role, style: GoogleFonts.outfit(
                                  fontSize: 11, color: VSColors.sub,
                                )),
                              ])),
                              const Icon(Icons.chat_bubble_outline, size: 16, color: VSColors.muted),
                            ]),
                          ),
                        );
                      },
                    ),
        ),
      ]),
    );
  }

  Color _roleColor(int userType) {
    return switch (userType) {
      1 => VSColors.red,
      2 => VSColors.blue,
      3 => VSColors.teal,
      4 => VSColors.green,
      5 => VSColors.orange,
      6 => VSColors.purple,
      _ => VSColors.muted,
    };
  }
}
