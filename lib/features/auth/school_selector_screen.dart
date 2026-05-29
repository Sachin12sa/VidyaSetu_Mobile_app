import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/theme/vs_colors.dart';
import 'login_screen.dart';

class SchoolSelectorScreen extends StatefulWidget {
  const SchoolSelectorScreen({Key? key}) : super(key: key);

  @override
  State<SchoolSelectorScreen> createState() => _SchoolSelectorScreenState();
}

class _SchoolSelectorScreenState extends State<SchoolSelectorScreen> {
  final _controller = TextEditingController();
  bool _focused = false;

  String get _preview => _controller.text.trim().toLowerCase().replaceAll(' ', '');

  void _continue() async {
    if (_preview.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('school_subdomain', _preview);
    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute(
      builder: (_) => LoginScreen(subdomain: _preview),
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VSColors.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(),
              // ── Logo + Title ──────────────────────────────────
              Column(children: [
                Container(
                  width: 72, height: 72,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF0E5C4A), VSColors.teal],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x5900C8A8),
                        blurRadius: 40, offset: Offset(0, 12),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text('S', style: GoogleFonts.outfit(
                    fontSize: 28, fontWeight: FontWeight.w900, color: Colors.white,
                  )),
                ),
                const SizedBox(height: 14),
                Text('Shikshara', style: GoogleFonts.outfit(
                  fontSize: 24, fontWeight: FontWeight.w800, color: VSColors.text,
                  letterSpacing: -0.5,
                )),
                const SizedBox(height: 4),
                Text('Run Your School, The Smart Way', style: GoogleFonts.outfit(
                  fontSize: 13, color: VSColors.sub,
                )),
              ]),
              const SizedBox(height: 40),

              // ── Input block ───────────────────────────────────
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Enter your school code', style: GoogleFonts.outfit(
                  fontSize: 15, fontWeight: FontWeight.w600, color: VSColors.text,
                )),
                const SizedBox(height: 14),

                // Input field
                Focus(
                  onFocusChange: (f) => setState(() => _focused = f),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    decoration: BoxDecoration(
                      color: VSColors.card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _focused ? VSColors.teal : VSColors.border,
                        width: 1.5,
                      ),
                      boxShadow: _focused ? [
                        BoxShadow(color: VSColors.tealBg, blurRadius: 0,
                          spreadRadius: 3),
                      ] : [],
                    ),
                    child: Row(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 14),
                        decoration: BoxDecoration(
                          border: Border(
                            right: BorderSide(color: VSColors.border, width: 1),
                          ),
                        ),
                        child: Text('yoursaas.com/', style: GoogleFonts.outfit(
                          fontSize: 13, color: VSColors.muted,
                        )),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          onChanged: (_) => setState(() {}),
                          style: GoogleFonts.outfit(
                            fontSize: 15, fontWeight: FontWeight.w600,
                            color: VSColors.text,
                          ),
                          decoration: InputDecoration(
                            hintText: 'e.g. sss, vidyapeeth',
                            hintStyle: GoogleFonts.outfit(
                              color: VSColors.muted, fontSize: 14,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14,
                            ),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),

                // Preview card
                if (_preview.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: VSColors.greenBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: VSColors.green.withValues(alpha: 0.2), width: 1,
                      ),
                    ),
                    child: Row(children: [
                      Container(
                        width: 28, height: 28,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF0E5C4A), VSColors.teal],
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          _preview.length >= 2
                              ? _preview.substring(0, 2).toUpperCase()
                              : _preview.toUpperCase(),
                          style: GoogleFonts.outfit(
                            fontSize: 10, fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('School Found', style: GoogleFonts.outfit(
                          fontSize: 12, fontWeight: FontWeight.w700,
                          color: VSColors.green,
                        )),
                        Text('$_preview.yoursaas.com', style: GoogleFonts.outfit(
                          fontSize: 11, color: VSColors.sub,
                        )),
                      ]),
                      const Spacer(),
                      const Icon(Icons.check, color: VSColors.green, size: 16),
                    ]),
                  ),
                ],

                const SizedBox(height: 16),

                // Continue button
                SizedBox(
                  width: double.infinity,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    child: ElevatedButton(
                      onPressed: _preview.isNotEmpty ? _continue : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _preview.isNotEmpty
                            ? VSColors.teal
                            : VSColors.muted.withValues(alpha: 0.27),
                        foregroundColor: _preview.isNotEmpty
                            ? Colors.white
                            : VSColors.muted,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 0,
                        shadowColor: Colors.transparent,
                      ),
                      child: Text('Continue →', style: GoogleFonts.outfit(
                        fontSize: 15, fontWeight: FontWeight.w700,
                      )),
                    ),
                  ),
                ),
              ]),
              const Spacer(),

              // Footer
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Text(
                  'Contact your school admin for the school code',
                  style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
