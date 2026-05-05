import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_section_label.dart';

class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({Key? key}) : super(key: key);

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen>
    with SingleTickerProviderStateMixin {
  bool _scanned = false;
  late AnimationController _ctrl;
  late Animation<double> _scanAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _scanAnim = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _simulateScan() {
    setState(() => _scanned = true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const VSSectionLabel(label: 'QR Attendance'),
        if (!_scanned) ...[
          // Scanner box
          VSCard(
            padding: const EdgeInsets.all(0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 280,
                color: const Color(0xFF07111C),
                child: Stack(children: [
                  // Dark overlay with cut-out feel
                  Center(
                    child: Container(
                      width: 200, height: 200,
                      decoration: BoxDecoration(
                        border: Border.all(color: VSColors.teal, width: 2),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Stack(children: [
                        // Corner markers
                        ..._corners(),
                        // Animated scan line
                        AnimatedBuilder(
                          animation: _scanAnim,
                          builder: (ctx, _) => Positioned(
                            top: _scanAnim.value * 196,
                            left: 0, right: 0,
                            child: Container(
                              height: 2,
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    VSColors.teal.withOpacity(0),
                                    VSColors.teal,
                                    VSColors.teal.withOpacity(0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ]),
                    ),
                  ),
                  // Instructions
                  Positioned(
                    bottom: 16, left: 0, right: 0,
                    child: Text('Align student QR card in frame',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(
                        fontSize: 12, color: VSColors.muted,
                      )),
                  ),
                ]),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Simulate scan button (dev only)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _simulateScan,
              icon: const Icon(Icons.qr_code_scanner_outlined, size: 18, color: Colors.black),
              label: Text('Simulate Scan', style: GoogleFonts.outfit(
                fontSize: 14, fontWeight: FontWeight.w700, color: Colors.black,
              )),
              style: ElevatedButton.styleFrom(
                backgroundColor: VSColors.teal,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const VSSectionLabel(label: 'Recent Scans'),
          ..._recentScans.map((s) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: VSCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: VSColors.teal.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Text(s.name.substring(0, 2).toUpperCase(),
                    style: GoogleFonts.outfit(
                      fontSize: 13, fontWeight: FontWeight.w800, color: VSColors.teal,
                    )),
                ),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(s.name, style: GoogleFonts.outfit(
                    fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                  )),
                  Text('${s.cls} · Roll #${s.roll}', style: GoogleFonts.outfit(
                    fontSize: 11, color: VSColors.sub,
                  )),
                ])),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  const VSPill(label: '✓ Present', color: VSColors.green),
                  const SizedBox(height: 3),
                  Text(s.time, style: GoogleFonts.outfit(
                    fontSize: 10, color: VSColors.muted,
                  )),
                ]),
              ]),
            ),
          )),
        ],
        if (_scanned) ...[
          // Student card
          VSCard(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              Container(
                width: 70, height: 70,
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    VSColors.teal.withOpacity(0.3),
                    VSColors.teal.withOpacity(0.1),
                  ]),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text('AN', style: GoogleFonts.outfit(
                  fontSize: 26, fontWeight: FontWeight.w900, color: VSColors.teal,
                )),
              ),
              const SizedBox(height: 14),
              Text('Anil Sharma', style: GoogleFonts.outfit(
                fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
              )),
              Text('Class 10-A · Roll #05', style: GoogleFonts.outfit(
                fontSize: 13, color: VSColors.sub,
              )),
              const SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: const [
                VSPill(label: '✓ Present', color: VSColors.green),
                SizedBox(width: 8),
                VSPill(label: '87% Attendance', color: VSColors.teal),
              ]),
              const SizedBox(height: 20),
              Row(children: [
                _InfoChip('Father', 'Ram Sharma'),
                const SizedBox(width: 8),
                _InfoChip('Phone', '98XXXXXXXX'),
              ]),
              const SizedBox(height: 8),
              Row(children: [
                _InfoChip('Fees', 'Paid ✓'),
                const SizedBox(width: 8),
                _InfoChip('Hostel', 'Day Scholar'),
              ]),
            ]),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => setState(() => _scanned = false),
              style: ElevatedButton.styleFrom(
                backgroundColor: VSColors.teal,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: Text('Scan Next Student', style: GoogleFonts.outfit(
                fontSize: 14, fontWeight: FontWeight.w700, color: Colors.black,
              )),
            ),
          ),
        ],
      ]),
    );
  }

  List<Widget> _corners() {
    const size = 16.0;
    const w = 2.5;
    return [
      Positioned(top: 0, left: 0, child: _Corner(size, w, top: true, left: true)),
      Positioned(top: 0, right: 0, child: _Corner(size, w, top: true, left: false)),
      Positioned(bottom: 0, left: 0, child: _Corner(size, w, top: false, left: true)),
      Positioned(bottom: 0, right: 0, child: _Corner(size, w, top: false, left: false)),
    ];
  }

  static const _recentScans = [
    _Scan('Anil Sharma', 'Class 10-A', '05', '7:04 AM'),
    _Scan('Priya Thapa', 'Class 10-A', '12', '7:06 AM'),
    _Scan('Ram Karki', 'Class 10-A', '18', '7:08 AM'),
  ];
}

class _Corner extends StatelessWidget {
  const _Corner(this.size, this.w, {required this.top, required this.left});
  final double size, w;
  final bool top, left;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size, height: size,
    child: CustomPaint(painter: _CornerPainter(w, top, left)),
  );
}

class _CornerPainter extends CustomPainter {
  const _CornerPainter(this.w, this.top, this.left);
  final double w;
  final bool top, left;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = VSColors.teal
      ..strokeWidth = w
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final x = left ? 0.0 : size.width;
    final y = top ? 0.0 : size.height;
    final dx = left ? size.width : -size.width;
    final dy = top ? size.height : -size.height;
    canvas.drawLine(Offset(x, y), Offset(x + dx, y), paint);
    canvas.drawLine(Offset(x, y), Offset(x, y + dy), paint);
  }

  @override
  bool shouldRepaint(_) => false;
}

class _InfoChip extends StatelessWidget {
  const _InfoChip(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: VSColors.surface,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: VSColors.border),
      ),
      child: Column(children: [
        Text(label, style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
        const SizedBox(height: 2),
        Text(value, style: GoogleFonts.outfit(
          fontSize: 12, fontWeight: FontWeight.w700, color: VSColors.text,
        )),
      ]),
    ),
  );
}

class _Scan {
  const _Scan(this.name, this.cls, this.roll, this.time);
  final String name, cls, roll, time;
}
