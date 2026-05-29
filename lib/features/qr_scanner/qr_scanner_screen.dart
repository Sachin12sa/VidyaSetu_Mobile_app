import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_section_label.dart';

// ─────────────────────────────────────────────────────────────────────────────
// QR Scanner Screen
// Uses real MobileScanner camera feed.  On a successful scan:
//   1. Calls GET /api/v1/qr/{code} to look up the student
//   2. Shows the student card with today's status + fee info
//   3. Teacher can then mark present/late/absent before confirming
// "Recent Scans" below the viewfinder is loaded from GET /api/v1/qr/recent
// ─────────────────────────────────────────────────────────────────────────────

class QRScannerScreen extends StatefulWidget {
  const QRScannerScreen({Key? key}) : super(key: key);

  @override
  State<QRScannerScreen> createState() => _QRScannerScreenState();
}

class _QRScannerScreenState extends State<QRScannerScreen>
    with SingleTickerProviderStateMixin {

  // ── Scanner controller ────────────────────────────────────────────────────
  final MobileScannerController _scanner = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
  );

  // ── State ─────────────────────────────────────────────────────────────────
  bool _cameraReady   = false;   // camera has started
  bool _lookingUp     = false;   // API call in flight
  bool _studentLoaded = false;   // student card ready
  String? _errorMsg;

  Map<String, dynamic>? _student;         // data from /qr/{code}
  List<Map<String, dynamic>> _recent = []; // data from /qr/recent
  bool _recentLoading = true;

  // Attendance type the teacher selects before confirming
  String _selectedType = 'present';
  bool _marking = false;
  bool _marked  = false;

  // Scan-line animation
  late AnimationController _lineCtrl;
  late Animation<double>   _lineAnim;

  @override
  void initState() {
    super.initState();
    _lineCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 2))
      ..repeat(reverse: true);
    _lineAnim = Tween(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _lineCtrl, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_cameraReady) {
      _cameraReady = true;
      _loadRecent();
    }
  }

  @override
  void dispose() {
    _scanner.dispose();
    _lineCtrl.dispose();
    super.dispose();
  }

  // ── Load recent scans ─────────────────────────────────────────────────────
  Future<void> _loadRecent() async {
    final client = VSScope.of(context).client;
    try {
      final res = await client.qrRecentScans();
      final records = (res['data']?['records'] ?? []) as List;
      if (mounted) {
        setState(() {
          _recent = records.map((r) => Map<String, dynamic>.from(r as Map)).toList();
          _recentLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _recentLoading = false);
    }
  }

  // ── Handle a QR scan from the camera ─────────────────────────────────────
  Future<void> _onQrDetected(BarcodeCapture capture) async {
    if (_lookingUp || _studentLoaded) return;
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (code == null || code.isEmpty) return;

    setState(() {
      _lookingUp  = true;
      _errorMsg   = null;
      _marked     = false;
      _selectedType = 'present';
    });

    final client = VSScope.of(context).client;
    try {
      final res = await client.qrLookup(code);
      final data = res['data'] as Map<String, dynamic>?;
      if (data == null) throw Exception('No student data in response');
      if (mounted) {
        setState(() {
          _student      = data;
          _studentLoaded = true;
          _lookingUp    = false;
          // Pre-select based on today_status if already marked
          final ts = data['today_status'] as String?;
          if (ts != null) _selectedType = ts;
          _marked = ts != null;
        });
      }
    } on Exception catch (e) {
      if (mounted) {
        setState(() {
          _lookingUp = false;
          _errorMsg  = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  // ── Mark attendance ───────────────────────────────────────────────────────
  Future<void> _markAttendance() async {
    final s = _student;
    if (s == null) return;
    setState(() => _marking = true);
    final client = VSScope.of(context).client;
    try {
      await client.qrMark({
        'student_id': s['id'],
        'class_id':   s['class_id'] ?? 0,
        'section_id': s['section_id'],
        'date':       DateTime.now().toIso8601String().substring(0, 10),
        'type':       _selectedType,
      });
      if (mounted) {
        setState(() {
          _marking = false;
          _marked  = true;
        });
        // Refresh recent list in background
        _loadRecent();
      }
    } catch (e) {
      if (mounted) {
        setState(() => _marking = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not mark attendance: $e')),
        );
      }
    }
  }

  // ── Reset back to camera ──────────────────────────────────────────────────
  void _reset() {
    setState(() {
      _studentLoaded = false;
      _student       = null;
      _errorMsg      = null;
      _marked        = false;
      _marking       = false;
    });
  }

  // ─────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const VSSectionLabel(label: 'QR Attendance'),

        // ── Camera / Student card ───────────────────────────────────────
        if (!_studentLoaded) ...[
          _buildScannerBox(),
          if (_errorMsg != null) ...[
            const SizedBox(height: 10),
            _buildErrorBanner(_errorMsg!),
          ],
          if (_lookingUp) ...[
            const SizedBox(height: 16),
            const Center(child: CircularProgressIndicator()),
          ],
        ] else ...[
          _buildStudentCard(),
          const SizedBox(height: 16),
          _buildActionRow(),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _reset,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: VSColors.border),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('Scan Next Student', style: GoogleFonts.outfit(
                fontSize: 14, fontWeight: FontWeight.w600, color: VSColors.sub,
              )),
            ),
          ),
        ],

        const SizedBox(height: 24),

        // ── Recent scans ────────────────────────────────────────────────
        const VSSectionLabel(label: 'Recent Scans'),
        if (_recentLoading)
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_recent.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(child: Text('No scans yet today', style: GoogleFonts.outfit(
              fontSize: 13, color: VSColors.muted,
            ))),
          )
        else
          ..._recent.map((s) => _buildRecentItem(s)),
      ]),
    );
  }

  // ── Scanner viewfinder box ────────────────────────────────────────────────
  Widget _buildScannerBox() {
    return VSCard(
      padding: const EdgeInsets.all(0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 280,
          child: Stack(children: [
            // Live camera feed
            MobileScanner(
              controller: _scanner,
              onDetect: _onQrDetected,
              errorBuilder: (ctx, err, child) => Container(
                color: const Color(0xFF07111C),
                alignment: Alignment.center,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.camera_alt_outlined, color: VSColors.muted, size: 32),
                  const SizedBox(height: 8),
                  Text('Camera unavailable', style: GoogleFonts.outfit(
                    fontSize: 12, color: VSColors.muted,
                  )),
                  Text(err.errorCode.toString(), style: GoogleFonts.outfit(
                    fontSize: 10, color: VSColors.muted,
                  )),
                ]),
              ),
            ),

            // Dark overlay (top + bottom strips) to focus on the centre frame
            Positioned.fill(
              child: IgnorePointer(
                child: Column(children: [
                  Expanded(child: Container(color: Colors.black54)),
                  Row(children: [
                    Container(width: 55, height: 200, color: Colors.black54),
                    const SizedBox(width: 200, height: 200), // clear zone
                    Expanded(child: Container(color: Colors.black54)),
                  ]),
                  Expanded(child: Container(color: Colors.black54)),
                ]),
              ),
            ),

            // Scan frame + animated line
            Center(
              child: SizedBox(
                width: 200, height: 200,
                child: Stack(children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: VSColors.teal.withValues(alpha: 0.4), width: 1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const SizedBox.expand(),
                  ),
                  ..._corners(),
                  // Scan line
                  AnimatedBuilder(
                    animation: _lineAnim,
                    builder: (ctx, _) => Positioned(
                      top: _lineAnim.value * 196,
                      left: 0, right: 0,
                      child: Container(
                        height: 2,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [
                            VSColors.teal.withValues(alpha: 0),
                            VSColors.teal,
                            VSColors.teal.withValues(alpha: 0),
                          ]),
                        ),
                      ),
                    ),
                  ),
                ]),
              ),
            ),

            // Bottom label
            Positioned(
              bottom: 14, left: 0, right: 0,
              child: Text(
                'Align student QR card in frame',
                textAlign: TextAlign.center,
                style: GoogleFonts.outfit(fontSize: 12, color: Colors.white70),
              ),
            ),

            // Torch toggle button
            Positioned(
              top: 10, right: 10,
              child: IconButton(
                onPressed: () => _scanner.toggleTorch(),
                icon: const Icon(Icons.flashlight_on_outlined, color: Colors.white70, size: 22),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  // ── Student card shown after successful scan ──────────────────────────────
  Widget _buildStudentCard() {
    final s = _student!;
    final name     = (s['name']      ?? 'Student').toString();
    final initials = (s['initials']  ?? name.substring(0, 2).toUpperCase()).toString();
    final cls      = (s['class_name']   ?? '').toString();
    final sec      = (s['section_name'] ?? '').toString();
    final roll     = (s['roll_number']  ?? '').toString();
    final pct      = ((s['attendance_percentage'] ?? 0) as num).toStringAsFixed(1);
    final feeStatus = (s['fee_status'] ?? 'clear').toString();
    final admNo    = (s['admission_number'] ?? '').toString();

    final Color pctColor = double.tryParse(pct)! >= 75 ? VSColors.green
        : double.tryParse(pct)! >= 50 ? VSColors.orange
        : VSColors.red;

    return VSCard(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        // Avatar
        Container(
          width: 70, height: 70,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              VSColors.teal.withValues(alpha: 0.3),
              VSColors.teal.withValues(alpha: 0.1),
            ]),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(initials, style: GoogleFonts.outfit(
            fontSize: 26, fontWeight: FontWeight.w900, color: VSColors.teal,
          )),
        ),
        const SizedBox(height: 12),
        Text(name, style: GoogleFonts.outfit(
          fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
        )),
        Text(
          [if (cls.isNotEmpty) cls, if (sec.isNotEmpty) sec, if (roll.isNotEmpty) 'Roll #$roll'].join(' · '),
          style: GoogleFonts.outfit(fontSize: 13, color: VSColors.sub),
        ),
        if (admNo.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('Adm# $admNo', style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted)),
        ],
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          VSPill(label: '$pct% Attendance', color: pctColor),
          const SizedBox(width: 8),
          VSPill(
            label: feeStatus == 'clear' ? 'Fees Clear ✓' : 'Fee Due ⚠',
            color: feeStatus == 'clear' ? VSColors.green : VSColors.orange,
          ),
        ]),
        if (_marked) ...[
          const SizedBox(height: 12),
          VSPill(label: '✓ Marked: $_selectedType', color: VSColors.green),
        ],
      ]),
    );
  }

  // ── Attendance type selector + confirm button ─────────────────────────────
  Widget _buildActionRow() {
    const types = [
      ('present',  '✓ Present',  VSColors.green),
      ('late',     '⏱ Late',     VSColors.orange),
      ('absent',   '✗ Absent',   VSColors.red),
      ('half_day', '½ Half Day', VSColors.blue),
    ];

    return Column(children: [
      // Type chips
      Row(children: types.map((t) {
        final (key, label, color) = t;
        final selected = _selectedType == key;
        return Expanded(
          child: GestureDetector(
            onTap: _marked ? null : () => setState(() => _selectedType = key),
            child: Container(
              margin: const EdgeInsets.only(right: 6),
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: selected ? color.withValues(alpha: 0.15) : VSColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: selected ? color : VSColors.border,
                  width: selected ? 1.5 : 1,
                ),
              ),
              alignment: Alignment.center,
              child: Text(label, style: GoogleFonts.outfit(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? color : VSColors.sub,
              )),
            ),
          ),
        );
      }).toList()),
      const SizedBox(height: 12),
      // Confirm button
      SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _marked || _marking ? null : _markAttendance,
          style: ElevatedButton.styleFrom(
            backgroundColor: _marked ? VSColors.green.withValues(alpha: 0.6) : VSColors.teal,
            disabledBackgroundColor: _marked ? VSColors.green.withValues(alpha: 0.6) : null,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 0,
          ),
          child: _marking
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
              : Text(
                  _marked ? 'Attendance Saved ✓' : 'Confirm $_selectedType',
                  style: GoogleFonts.outfit(
                    fontSize: 14, fontWeight: FontWeight.w700,
                    color: Colors.black,
                  ),
                ),
        ),
      ),
    ]);
  }

  // ── Error banner ──────────────────────────────────────────────────────────
  Widget _buildErrorBanner(String msg) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: VSColors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: VSColors.red.withValues(alpha: 0.3)),
      ),
      child: Row(children: [
        const Icon(Icons.error_outline, color: VSColors.red, size: 18),
        const SizedBox(width: 8),
        Expanded(child: Text(msg, style: GoogleFonts.outfit(
          fontSize: 12, color: VSColors.red,
        ))),
        GestureDetector(
          onTap: () => setState(() => _errorMsg = null),
          child: const Icon(Icons.close, color: VSColors.red, size: 16),
        ),
      ]),
    );
  }

  // ── Recent scan item ──────────────────────────────────────────────────────
  Widget _buildRecentItem(Map<String, dynamic> s) {
    final name  = (s['name']         ?? 'Student').toString();
    final cls   = (s['class_name']   ?? '').toString();
    final sec   = (s['section_name'] ?? '').toString();
    final roll  = (s['roll_number']  ?? '').toString();
    final type  = (s['type']         ?? 'present').toString();
    final time  = (s['time']         ?? '').toString();

    final initials = name.length >= 2 ? name.substring(0, 2).toUpperCase() : name.toUpperCase();

    Color typeColor = VSColors.green;
    String typeLabel = '✓ Present';
    switch (type) {
      case 'absent':   typeColor = VSColors.red;    typeLabel = '✗ Absent';   break;
      case 'late':     typeColor = VSColors.orange;  typeLabel = '⏱ Late';    break;
      case 'half_day': typeColor = VSColors.blue;    typeLabel = '½ Half Day'; break;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: VSCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: typeColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(initials, style: GoogleFonts.outfit(
              fontSize: 13, fontWeight: FontWeight.w800, color: typeColor,
            )),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: GoogleFonts.outfit(
              fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
            )),
            Text(
              [if (cls.isNotEmpty) cls, if (sec.isNotEmpty) sec, if (roll.isNotEmpty) 'Roll #$roll'].join(' · '),
              style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
            ),
          ])),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            VSPill(label: typeLabel, color: typeColor),
            const SizedBox(height: 3),
            Text(time, style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
          ]),
        ]),
      ),
    );
  }

  // ── Corner markers for the scan frame ────────────────────────────────────
  List<Widget> _corners() {
    const size = 16.0;
    const w = 2.5;
    return [
      Positioned(top: 0,  left: 0,  child: _Corner(size, w, top: true,  left: true)),
      Positioned(top: 0,  right: 0, child: _Corner(size, w, top: true,  left: false)),
      Positioned(bottom: 0, left: 0,  child: _Corner(size, w, top: false, left: true)),
      Positioned(bottom: 0, right: 0, child: _Corner(size, w, top: false, left: false)),
    ];
  }
}

// ── Corner painter ────────────────────────────────────────────────────────────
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
    final x  = left ? 0.0 : size.width;
    final y  = top  ? 0.0 : size.height;
    final dx = left ? size.width  : -size.width;
    final dy = top  ? size.height : -size.height;
    canvas.drawLine(Offset(x, y), Offset(x + dx, y), paint);
    canvas.drawLine(Offset(x, y), Offset(x, y + dy), paint);
  }

  @override
  bool shouldRepaint(_) => false;
}
