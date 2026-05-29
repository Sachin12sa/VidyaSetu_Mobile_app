import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/api/api_client.dart';
import '../../core/theme/vs_colors.dart';

/// Emergency broadcast bottom sheet.
/// Opened from the admin dashboard Quick Actions.
class AdminBroadcastSheet extends StatefulWidget {
  const AdminBroadcastSheet({Key? key, required this.client}) : super(key: key);
  final ApiClient client;

  @override
  State<AdminBroadcastSheet> createState() => _AdminBroadcastSheetState();
}

class _AdminBroadcastSheetState extends State<AdminBroadcastSheet> {
  final _titleCtrl   = TextEditingController();
  final _messageCtrl = TextEditingController();

  // active targets — 'all' means everyone
  Set<String> _targets = {'all'};
  bool _isUrgent = false;
  bool _sending  = false;

  // (value, label)
  static const _opts = [
    ('all',      'Everyone'),
    ('students', 'Students'),
    ('parents',  'Parents'),
    ('teachers', 'Teachers'),
    ('staff',    'Staff'),
  ];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _messageCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final title   = _titleCtrl.text.trim();
    final message = _messageCtrl.text.trim();
    if (title.isEmpty || message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title and message are required')),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      await widget.client.broadcastNotice({
        'title':     title,
        'message':   message,
        'target':    _targets.contains('all') ? 'all' : _targets.join(','),
        'is_urgent': _isUrgent,
      });
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            '📢 Broadcast sent${_isUrgent ? ' (Urgent)' : ''} ✓',
          ),
          backgroundColor: VSColors.green,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _sending = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed: ${e.toString().length > 80 ? '${e.toString().substring(0, 80)}…' : e}'),
        ));
      }
    }
  }

  void _toggleTarget(String val) {
    setState(() {
      if (val == 'all') {
        _targets = {'all'};
      } else {
        _targets.remove('all');
        if (_targets.contains(val)) {
          _targets.remove(val);
          if (_targets.isEmpty) _targets = {'all'};
        } else {
          _targets.add(val);
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 28),
      child: SingleChildScrollView(
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
          // ── Header ──────────────────────────────────────────────
          Row(children: [
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(
                color: VSColors.red.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.campaign_outlined,
                  color: VSColors.red, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
                child:
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Emergency Broadcast',
                  style: GoogleFonts.outfit(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: VSColors.text)),
              Text('Notify your school instantly',
                  style:
                      GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
            ])),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child:
                  const Icon(Icons.close, color: VSColors.muted, size: 20),
            ),
          ]),
          const SizedBox(height: 18),

          // ── Subject ──────────────────────────────────────────────
          _label('Subject / Title *'),
          const SizedBox(height: 6),
          _Field(hint: 'e.g. School closed tomorrow', ctrl: _titleCtrl),
          const SizedBox(height: 12),

          // ── Message body ─────────────────────────────────────────
          _label('Message *'),
          const SizedBox(height: 6),
          _Field(
            hint: 'Type the full message here…',
            ctrl: _messageCtrl,
            maxLines: 4,
          ),
          const SizedBox(height: 14),

          // ── Audience ─────────────────────────────────────────────
          _label('Send to:'),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: _opts.map(((String, String) opt) {
              final val   = opt.$1;
              final label = opt.$2;
              final active = _targets.contains(val);
              return GestureDetector(
                onTap: () => _toggleTarget(val),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: active
                        ? VSColors.red.withValues(alpha: 0.11)
                        : VSColors.surface,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(
                      color: active
                          ? VSColors.red.withValues(alpha: 0.4)
                          : VSColors.border,
                    ),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (active)
                      const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Icon(Icons.check_circle,
                            size: 11, color: VSColors.red),
                      ),
                    Text(label,
                        style: GoogleFonts.outfit(
                          fontSize: 12,
                          fontWeight: active
                              ? FontWeight.w700
                              : FontWeight.w400,
                          color: active ? VSColors.red : VSColors.muted,
                        )),
                  ]),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // ── Urgent toggle ────────────────────────────────────────
          GestureDetector(
            onTap: () => setState(() => _isUrgent = !_isUrgent),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.symmetric(
                  horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: _isUrgent
                    ? VSColors.orange.withValues(alpha: 0.09)
                    : VSColors.surface,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: _isUrgent
                      ? VSColors.orange.withValues(alpha: 0.35)
                      : VSColors.border,
                ),
              ),
              child: Row(children: [
                Icon(
                  _isUrgent
                      ? Icons.warning_amber_rounded
                      : Icons.info_outline,
                  color: _isUrgent ? VSColors.orange : VSColors.muted,
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                  Text('Mark as Urgent',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _isUrgent
                            ? VSColors.orange
                            : VSColors.text,
                      )),
                  Text(
                    'Shows ⚠️ banner + triggers push notification immediately',
                    style: GoogleFonts.outfit(
                        fontSize: 10, color: VSColors.sub),
                  ),
                ])),
                // Toggle pill
                _Toggle(active: _isUrgent, color: VSColors.orange),
              ]),
            ),
          ),
          const SizedBox(height: 18),

          // ── Broadcast button ─────────────────────────────────────
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _sending ? null : _send,
              style: ElevatedButton.styleFrom(
                backgroundColor: VSColors.red,
                disabledBackgroundColor:
                    VSColors.red.withValues(alpha: 0.4),
                padding: const EdgeInsets.symmetric(vertical: 14),
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: _sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.campaign,
                            color: Colors.white, size: 18),
                        const SizedBox(width: 6),
                        Text('Broadcast Now',
                            style: GoogleFonts.outfit(
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              fontSize: 15,
                            )),
                      ],
                    ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _label(String text) => Text(text,
      style: GoogleFonts.outfit(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: VSColors.sub));
}

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

class _Field extends StatelessWidget {
  const _Field(
      {required this.hint, required this.ctrl, this.maxLines = 1});
  final String hint;
  final TextEditingController ctrl;
  final int maxLines;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: VSColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: VSColors.border),
        ),
        child: TextField(
          controller: ctrl,
          maxLines: maxLines,
          style: GoogleFonts.outfit(fontSize: 14, color: VSColors.text),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.outfit(
                color: VSColors.muted, fontSize: 13),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
                horizontal: 14, vertical: 12),
          ),
        ),
      );
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.active, required this.color});
  final bool active;
  final Color color;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 44,
        height: 24,
        decoration: BoxDecoration(
          color: active
              ? color
              : VSColors.muted.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: AnimatedAlign(
          alignment:
              active ? Alignment.centerRight : Alignment.centerLeft,
          duration: const Duration(milliseconds: 150),
          child: Padding(
            padding: const EdgeInsets.all(2),
            child: Container(
              width: 20,
              height: 20,
              decoration: const BoxDecoration(
                  color: Colors.white, shape: BoxShape.circle),
            ),
          ),
        ),
      );
}
