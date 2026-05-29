import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_section_label.dart';

class TransportScreen extends StatelessWidget {
  const TransportScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final scope    = VSScope.of(context);
    final userType = scope.user.userType;
    final tabRole  = scope.user.tabRole;

    if (userType == 1 || tabRole == 'principal') {
      return _AdminTransportView();
    }
    if (userType == 4) {
      return _ParentTransportView();
    }
    // Student + employees
    return _StudentTransportView();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Student — single bus card
// ─────────────────────────────────────────────────────────────────────────────

class _StudentTransportView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: client.transportMyBus,
      skeletonRows: 4,
      builder: (res) {
        final raw = res['data'];
        final bus = (raw is Map ? raw['bus'] : null) as Map<String, dynamic>?;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const VSSectionLabel(label: 'My Transport'),
            if (bus == null)
              const VSEmptyState(
                icon: Icons.directions_bus_outlined,
                title: 'No bus assigned',
                subtitle: 'Contact the school office to get a bus allotment',
              )
            else
              _BusCard(bus: bus),
          ]),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Parent — one card per child
// ─────────────────────────────────────────────────────────────────────────────

class _ParentTransportView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: client.transportMyBus,
      skeletonRows: 5,
      builder: (res) {
        final raw      = res['data'];
        final children = (raw is Map ? (raw['children'] ?? []) : []) as List;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const VSSectionLabel(label: 'Children\'s Transport'),
            if (children.isEmpty)
              const VSEmptyState(
                icon: Icons.directions_bus_outlined,
                title: 'No bus assigned',
                subtitle: 'Your children have no bus allotments yet',
              )
            else
              ...children.map((child) {
                final name = (child['student_name'] ?? 'Child').toString();
                final bus  = child['bus'] as Map<String, dynamic>?;
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8, top: 4),
                    child: Text(name, style: GoogleFonts.outfit(
                      fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.sub)),
                  ),
                  if (bus == null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: VSCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(children: [
                          const Icon(Icons.directions_bus_outlined, color: VSColors.muted, size: 20),
                          const SizedBox(width: 10),
                          Text('No bus assigned', style: GoogleFonts.outfit(
                            fontSize: 13, color: VSColors.muted)),
                        ]),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _BusCard(bus: bus),
                    ),
                ]);
              }),
          ]),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Admin / Principal — route list
// ─────────────────────────────────────────────────────────────────────────────

class _AdminTransportView extends StatefulWidget {
  @override
  State<_AdminTransportView> createState() => _AdminTransportViewState();
}

class _AdminTransportViewState extends State<_AdminTransportView> {
  int _expanded = -1;

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: client.transportRoutes,
      skeletonRows: 5,
      builder: (res) {
        final raw    = res['data'];
        final routes = (raw is Map ? (raw['routes'] ?? []) : []) as List;
        final total  = raw is Map ? (raw['total_students'] ?? 0) : 0;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(child: VSSectionLabel(label: 'Transport Routes')),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: VSColors.teal.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: VSColors.teal.withValues(alpha: 0.2)),
                ),
                child: Text('$total students', style: GoogleFonts.outfit(
                  fontSize: 11, fontWeight: FontWeight.w700, color: VSColors.teal)),
              ),
            ]),
            const SizedBox(height: 8),
            if (routes.isEmpty)
              const VSEmptyState(
                icon: Icons.route_outlined,
                title: 'No routes configured',
                subtitle: 'Add bus routes in the admin panel',
              )
            else
              ...routes.asMap().entries.map((e) {
                final i = e.key;
                final r = e.value as Map;
                return _RouteCard(
                  route: Map<String, dynamic>.from(r),
                  expanded: _expanded == i,
                  onToggle: () => setState(() => _expanded = _expanded == i ? -1 : i),
                );
              }),
          ]),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bus Card — student/parent view
// ─────────────────────────────────────────────────────────────────────────────

class _BusCard extends StatelessWidget {
  const _BusCard({required this.bus});
  final Map<String, dynamic> bus;

  static const _accent = VSColors.teal;

  @override
  Widget build(BuildContext context) {
    final busNo     = (bus['bus_number']      ?? 'N/A').toString();
    final route     = (bus['route_name']      ?? '').toString();
    final start     = (bus['start_point']     ?? '').toString();
    final end       = (bus['end_point']       ?? '').toString();
    final myStop    = (bus['my_stop']         ?? '').toString();
    final pickup    = (bus['pickup_time']     ?? '').toString();
    final drop      = (bus['drop_time']       ?? '').toString();
    final driver    = (bus['driver_name']     ?? '').toString();
    final driverPh  = (bus['driver_phone']    ?? '').toString();
    final conductor = (bus['conductor_name']  ?? '').toString();
    final condPh    = (bus['conductor_phone'] ?? '').toString();
    final fee       = bus['monthly_fee'];
    final stops     = (bus['all_stops']       ?? []) as List;

    return VSCard(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Bus number + route badge
        Row(children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.directions_bus_rounded, color: _accent, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(busNo, style: GoogleFonts.outfit(
              fontSize: 20, fontWeight: FontWeight.w900, color: VSColors.text,
              letterSpacing: 1.2)),
            if (route.isNotEmpty)
              Text(route, style: GoogleFonts.outfit(
                fontSize: 12, color: VSColors.sub)),
          ])),
          if (fee != null && fee != 0)
            VSPill(
              label: 'Rs. ${fee.toString()}/mo',
              color: VSColors.green,
            ),
        ]),

        if (start.isNotEmpty || end.isNotEmpty) ...[
          const SizedBox(height: 12),
          _RouteArrow(start: start, end: end),
        ],

        const SizedBox(height: 12),
        const Divider(color: VSColors.border, height: 1),
        const SizedBox(height: 12),

        // My stop + times
        if (myStop.isNotEmpty) ...[
          _InfoRow(icon: Icons.place_outlined, label: 'My Stop', value: myStop, color: _accent),
          if (pickup.isNotEmpty)
            _InfoRow(icon: Icons.access_time_rounded, label: 'Pickup', value: pickup, color: VSColors.blue),
          if (drop.isNotEmpty)
            _InfoRow(icon: Icons.access_time_outlined, label: 'Drop', value: drop, color: VSColors.orange),
          const SizedBox(height: 4),
        ],

        // Driver
        if (driver.isNotEmpty) ...[
          _PhoneRow(
            icon: Icons.person_outline,
            label: 'Driver',
            name: driver,
            phone: driverPh,
            color: VSColors.teal,
          ),
        ],

        // Conductor
        if (conductor.isNotEmpty) ...[
          const SizedBox(height: 4),
          _PhoneRow(
            icon: Icons.support_agent_outlined,
            label: 'Conductor',
            name: conductor,
            phone: condPh,
            color: VSColors.violet,
          ),
        ],

        // All stops expandable
        if (stops.isNotEmpty) ...[
          const SizedBox(height: 12),
          _StopsTimeline(stops: stops, myStop: myStop),
        ],
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Route Card — admin list item
// ─────────────────────────────────────────────────────────────────────────────

class _RouteCard extends StatelessWidget {
  const _RouteCard({
    required this.route,
    required this.expanded,
    required this.onToggle,
  });
  final Map<String, dynamic> route;
  final bool expanded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final name     = (route['route_name'] ?? 'Route').toString();
    final start    = (route['start_point'] ?? '').toString();
    final end      = (route['end_point']   ?? '').toString();
    final students = route['student_count'] ?? 0;
    final fee      = route['monthly_fee'] ?? 0;
    final busNo    = (route['bus_number']  ?? '').toString();
    final driver   = (route['driver_name'] ?? '').toString();
    final driverPh = (route['driver_phone'] ?? '').toString();
    final stops    = (route['stops'] ?? []) as List;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: VSCard(
        padding: EdgeInsets.zero,
        child: Column(children: [
          // Header row (always visible)
          GestureDetector(
            onTap: onToggle,
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(
                  width: 40, height: 40,
                  decoration: BoxDecoration(
                    color: VSColors.teal.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.directions_bus_outlined, color: VSColors.teal, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: GoogleFonts.outfit(
                    fontSize: 14, fontWeight: FontWeight.w700, color: VSColors.text)),
                  if (start.isNotEmpty || end.isNotEmpty)
                    Text(
                      [if (start.isNotEmpty) start, if (end.isNotEmpty) end].join(' → '),
                      style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
                      maxLines: 1, overflow: TextOverflow.ellipsis,
                    ),
                ])),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  VSPill(label: '$students students', color: VSColors.blue),
                  if (fee != 0) ...[
                    const SizedBox(height: 3),
                    Text('Rs. $fee/mo', style: GoogleFonts.outfit(
                      fontSize: 10, color: VSColors.muted)),
                  ],
                ]),
                const SizedBox(width: 8),
                Icon(
                  expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                  color: VSColors.muted, size: 20),
              ]),
            ),
          ),

          // Expanded detail
          if (expanded) ...[
            const Divider(color: VSColors.border, height: 1),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (busNo.isNotEmpty)
                  _InfoRow(icon: Icons.directions_bus_outlined,
                      label: 'Bus', value: busNo, color: VSColors.teal),
                if (driver.isNotEmpty)
                  _PhoneRow(icon: Icons.person_outline, label: 'Driver',
                      name: driver, phone: driverPh, color: VSColors.teal),
                if (stops.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text('Stops', style: GoogleFonts.outfit(
                    fontSize: 12, fontWeight: FontWeight.w600, color: VSColors.sub)),
                  const SizedBox(height: 6),
                  ...stops.map((s) {
                    final stopName = (s['stop_name'] ?? '').toString();
                    final pickup   = (s['pickup_time'] ?? '').toString();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(children: [
                        Container(
                          width: 7, height: 7,
                          decoration: BoxDecoration(
                            color: VSColors.teal, shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(stopName,
                          style: GoogleFonts.outfit(fontSize: 12, color: VSColors.text))),
                        if (pickup.isNotEmpty)
                          Text(pickup, style: GoogleFonts.outfit(
                            fontSize: 11, color: VSColors.muted)),
                      ]),
                    );
                  }),
                ],
              ]),
            ),
          ],
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sub-widgets
// ─────────────────────────────────────────────────────────────────────────────

class _RouteArrow extends StatelessWidget {
  const _RouteArrow({required this.start, required this.end});
  final String start, end;

  @override
  Widget build(BuildContext context) => Row(children: [
    Expanded(child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: VSColors.teal.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(start, style: GoogleFonts.outfit(
        fontSize: 11, fontWeight: FontWeight.w600, color: VSColors.teal),
        textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
    )),
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Icon(Icons.arrow_forward_rounded, size: 14, color: VSColors.muted),
    ),
    Expanded(child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: VSColors.orange.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(end, style: GoogleFonts.outfit(
        fontSize: 11, fontWeight: FontWeight.w600, color: VSColors.orange),
        textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
    )),
  ]);
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label,
      required this.value, required this.color});
  final IconData icon;
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Row(children: [
      Icon(icon, size: 14, color: color),
      const SizedBox(width: 6),
      Text('$label: ', style: GoogleFonts.outfit(
        fontSize: 12, color: VSColors.muted)),
      Expanded(child: Text(value, style: GoogleFonts.outfit(
        fontSize: 12, fontWeight: FontWeight.w600, color: VSColors.text),
        maxLines: 1, overflow: TextOverflow.ellipsis)),
    ]),
  );
}

class _PhoneRow extends StatelessWidget {
  const _PhoneRow({required this.icon, required this.label,
      required this.name, required this.phone, required this.color});
  final IconData icon;
  final String label, name, phone;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Row(children: [
      Icon(icon, size: 14, color: color),
      const SizedBox(width: 6),
      Text('$label: ', style: GoogleFonts.outfit(fontSize: 12, color: VSColors.muted)),
      Expanded(child: Text(name, style: GoogleFonts.outfit(
        fontSize: 12, fontWeight: FontWeight.w600, color: VSColors.text),
        maxLines: 1, overflow: TextOverflow.ellipsis)),
      if (phone.isNotEmpty)
        GestureDetector(
          onTap: () async {
            // Copy to clipboard (url_launcher not available — safe fallback)
            await Clipboard.setData(ClipboardData(text: phone));
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Phone copied: $phone'),
              backgroundColor: color,
              duration: const Duration(seconds: 2),
            ));
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: color.withValues(alpha: 0.2)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.phone_outlined, size: 11, color: color),
              const SizedBox(width: 3),
              Text(phone, style: GoogleFonts.outfit(
                fontSize: 10, fontWeight: FontWeight.w700, color: color)),
            ]),
          ),
        ),
    ]),
  );
}

class _StopsTimeline extends StatefulWidget {
  const _StopsTimeline({required this.stops, required this.myStop});
  final List stops;
  final String myStop;

  @override
  State<_StopsTimeline> createState() => _StopsTimelineState();
}

class _StopsTimelineState extends State<_StopsTimeline> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final sorted = List.from(widget.stops)
      ..sort((a, b) => ((a['stop_order'] ?? 0) as int)
          .compareTo((b['stop_order'] ?? 0) as int));

    final visible = _expanded ? sorted : sorted.take(3).toList();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      GestureDetector(
        onTap: () => setState(() => _expanded = !_expanded),
        child: Row(children: [
          Text('Route Stops (${sorted.length})', style: GoogleFonts.outfit(
            fontSize: 12, fontWeight: FontWeight.w600, color: VSColors.sub)),
          const Spacer(),
          Icon(_expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
              size: 16, color: VSColors.muted),
        ]),
      ),
      const SizedBox(height: 8),
      ...visible.asMap().entries.map((e) {
        final i      = e.key;
        final stop   = e.value as Map;
        final name   = (stop['stop_name']  ?? '').toString();
        final pickup = (stop['pickup_time'] ?? '').toString();
        final drop   = (stop['drop_time']  ?? '').toString();
        final isLast = i == visible.length - 1;
        final isMine = name == widget.myStop;

        return IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 20,
              child: Column(children: [
                Container(
                  width: isMine ? 12 : 8,
                  height: isMine ? 12 : 8,
                  decoration: BoxDecoration(
                    color: isMine ? VSColors.teal : VSColors.border,
                    shape: BoxShape.circle,
                    border: isMine ? Border.all(color: VSColors.teal, width: 2) : null,
                  ),
                ),
                if (!isLast) Expanded(child: Container(
                  width: 1, color: VSColors.border)),
              ]),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
                child: Row(children: [
                  Expanded(child: Text(name, style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: isMine ? FontWeight.w700 : FontWeight.w400,
                    color: isMine ? VSColors.teal : VSColors.text,
                  ))),
                  if (pickup.isNotEmpty)
                    Text(pickup, style: GoogleFonts.outfit(
                      fontSize: 10, color: VSColors.muted)),
                  if (drop.isNotEmpty && drop != pickup) ...[
                    Text(' / ', style: GoogleFonts.outfit(fontSize: 10, color: VSColors.border)),
                    Text(drop, style: GoogleFonts.outfit(
                      fontSize: 10, color: VSColors.muted)),
                  ],
                ]),
              ),
            ),
          ]),
        );
      }),
      if (!_expanded && sorted.length > 3) ...[
        const SizedBox(height: 4),
        GestureDetector(
          onTap: () => setState(() => _expanded = true),
          child: Text('+${sorted.length - 3} more stops',
            style: GoogleFonts.outfit(
              fontSize: 11, color: VSColors.teal, fontWeight: FontWeight.w600)),
        ),
      ],
    ]);
  }
}
