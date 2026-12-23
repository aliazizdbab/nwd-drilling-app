import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nwd_drilling_app/core/models/drilling_models.dart';
import 'package:nwd_drilling_app/core/state/app_state.dart';
import 'package:nwd_drilling_app/ui/theme/nwd_theme.dart';

/// Tab 7: Driller Screen + Fullscreen Large Driller HUD
class DrillerHudScreen extends StatefulWidget {
  const DrillerHudScreen({super.key});

  @override
  State<DrillerHudScreen> createState() => _DrillerHudScreenState();
}

class _DrillerHudScreenState extends State<DrillerHudScreen> {
  String _flowCheckStatus = 'Static (ثابت)';
  final List<String> _events = [];

  void _moveDepth(AppState app, double deltaFt, int deltaStands, String label) {
    final w = app.activeWell;
    final nextBit = (w.currentBitDepthFt + deltaFt).clamp(0.0, w.targetDepthFt + 500);
    final nextHole = nextBit > w.holeDepthFt ? nextBit : w.holeDepthFt;
    final nextSO = (w.standsOut + deltaStands).clamp(0, 500);
    app.updateActiveWell(
      w.copyWith(currentBitDepthFt: nextBit, holeDepthFt: nextHole, standsOut: nextSO),
      auditAction: 'DRILLER_MOVE_$label',
    );
    setState(() {
      _events.insert(0, '${TimeOfDay.now().format(context)} — $label → Bit: ${nextBit.toStringAsFixed(1)} ft');
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final well = app.activeWell;
    final s = app.s;
    final canEdit = app.canEditActiveWell;
    const ops = ['Drilling', 'Circulating', 'POOH', 'RIH', 'Standby'];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionCard(
          title: s.t('شاشة الحفار — غرفة التحكم اللحظية (Driller HUD)', 'Driller Control Room (HUD)'),
          icon: Icons.monitor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ops.map((op) {
                  return ChoiceChip(
                    label: Text(op),
                    selected: well.currentOperation == op,
                    onSelected: !canEdit
                        ? null
                        : (_) => app.updateActiveWell(well.copyWith(currentOperation: op), auditAction: 'SET_OP_$op'),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  MetricTile(label: s.t('عمق الدقاق', 'Bit Depth'), value: well.currentBitDepthFt.toStringAsFixed(1), unit: 'ft'),
                  MetricTile(label: s.t('عمق الحفرة', 'Hole Depth'), value: well.holeDepthFt.toStringAsFixed(1), unit: 'ft', accent: NwdColors.emerald),
                  MetricTile(label: s.t('المسافة للحذاء', 'To Shoe'), value: (well.currentBitDepthFt - well.casingShoeFt).toStringAsFixed(0), unit: 'ft', accent: NwdColors.amber),
                  MetricTile(label: 'Hook Load', value: well.estimatedHookLoadKlb.toStringAsFixed(1), unit: 'klb'),
                  MetricTile(label: 'Stands Out', value: '${well.standsOut}', unit: 'STD'),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ElevatedButton.icon(
                    onPressed: !canEdit ? null : () => _moveDepth(app, well.standLengthFt, -1, '+Stand'),
                    icon: const Icon(Icons.arrow_downward),
                    label: Text(s.t('+ ستاند (نزول)', '+ Stand (RIH)')),
                  ),
                  ElevatedButton.icon(
                    onPressed: !canEdit ? null : () => _moveDepth(app, -well.standLengthFt, 1, '-Stand'),
                    icon: const Icon(Icons.arrow_upward),
                    label: Text(s.t('− ستاند (سحب)', '- Stand (POOH)')),
                  ),
                  OutlinedButton(
                    onPressed: !canEdit ? null : () => _moveDepth(app, 31.0, 0, '+Joint'),
                    child: Text(s.t('+ جوينت', '+ Joint')),
                  ),
                  OutlinedButton(
                    onPressed: !canEdit ? null : () => _moveDepth(app, -31.0, 0, '-Joint'),
                    child: Text(s.t('− جوينت', '- Joint')),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: NwdColors.emerald, foregroundColor: Colors.white),
                    onPressed: () => setState(() {
                      _flowCheckStatus = 'Static (ثابت)';
                      _events.insert(0, '${TimeOfDay.now().format(context)} — Flow Check: STATIC');
                    }),
                    icon: const Icon(Icons.check_circle),
                    label: Text(s.t('Flow Check: ثابت', 'Flow Check: Static')),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: NwdColors.red, foregroundColor: Colors.white),
                    onPressed: () => setState(() {
                      _flowCheckStatus = 'FLOWING! (يتدفق)';
                      _events.insert(0, '${TimeOfDay.now().format(context)} — ALARM: WELL FLOWING!');
                    }),
                    icon: const Icon(Icons.warning),
                    label: Text(s.t('Flow Check: يتدفق!', 'Flow Check: Flowing!')),
                  ),
                  const SizedBox(width: 12),
                  Chip(label: Text(_flowCheckStatus)),
                ],
              ),
            ],
          ),
        ),
        SectionCard(
          title: s.t('آخر أحداث الحفار', 'Recent Driller Events'),
          icon: Icons.event_note,
          child: _events.isEmpty
              ? Text(s.t('لا توجد أحداث مسجلة في هذه الجلسة.', 'No session events yet.'), style: const TextStyle(color: NwdColors.textSecondary))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _events.take(15).map((e) => Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text('• $e'))).toList(),
                ),
        ),
      ],
    );
  }
}

/// Tab 8: Safety Alerts Center
class AlertsCenterScreen extends StatelessWidget {
  const AlertsCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final well = app.activeWell;
    final lim = well.alertLimits;
    final s = app.s;
    final canEdit = app.canEditActiveWellSpecs;

    final activeWarnings = <String>[];
    if (well.annularVelocityFtMin < lim.minAvFtMin) {
      activeWarnings.add(s.t('السرعة الحلقية AV أقل من الحد الأدنى (${lim.minAvFtMin} ft/min)', 'AV below min limit'));
    }
    if (well.annularVelocityFtMin > lim.maxAvFtMin) {
      activeWarnings.add(s.t('السرعة الحلقية AV أعلى من الحد الأقصى (${lim.maxAvFtMin} ft/min)', 'AV exceeds max limit'));
    }
    if (well.spm > lim.maxPumpSpm) {
      activeWarnings.add(s.t('سرعة المضخة SPM تجاوزت الحد الأقصى (${lim.maxPumpSpm})', 'Pump SPM above max limit'));
    }
    if ((well.currentBitDepthFt - well.casingShoeFt).abs() < 100) {
      activeWarnings.add(s.t('الدقاق قريب جداً من حذاء الغلاف (Casing Shoe Proximity)', 'Bit near Casing Shoe!'));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionCard(
          title: s.t('التنبيهات النشطة الآن (${activeWarnings.length})', 'Active Safety Alerts (${activeWarnings.length})'),
          icon: Icons.notifications_active,
          child: activeWarnings.isEmpty
              ? Row(
                  children: [
                    const Icon(Icons.verified, color: NwdColors.emerald),
                    const SizedBox(width: 8),
                    Text(s.t('جميع مؤشرات البئر ضمن حدود الأمان القياسية.', 'All well parameters within safe limits.'),
                        style: const TextStyle(color: NwdColors.emerald)),
                  ],
                )
              : Column(
                  children: activeWarnings
                      .map((w) => ListTile(
                            leading: const Icon(Icons.warning_amber_rounded, color: NwdColors.red),
                            title: Text(w, style: const TextStyle(color: NwdColors.amber, fontWeight: FontWeight.bold)),
                          ))
                      .toList(),
                ),
        ),
        SectionCard(
          title: s.t('حدود الأمان والتنبيهات الصوتية', 'Safety Limits & Audio Settings'),
          icon: Icons.tune,
          child: Column(
            children: [
              SwitchListTile(
                title: Text(s.t('تفعيل التنبيهات الصوتية', 'Enable Audio Alerts')),
                value: lim.soundEnabled,
                onChanged: !canEdit
                    ? null
                    : (v) => app.updateActiveWell(well.copyWith(alertLimits: lim.copyWith(soundEnabled: v))),
              ),
              SwitchListTile(
                title: Text(s.t('تفعيل الاهتزاز (أندرويد)', 'Enable Vibration (Android)')),
                value: lim.vibrationEnabled,
                onChanged: !canEdit
                    ? null
                    : (v) => app.updateActiveWell(well.copyWith(alertLimits: lim.copyWith(vibrationEnabled: v))),
              ),
              ListTile(
                title: Text(s.t('حد زيادة الأحواض (Pit Gain)', 'Max Pit Gain Limit')),
                trailing: Text('${lim.maxPitGainBbl} bbl', style: const TextStyle(color: NwdColors.cyan, fontWeight: FontWeight.bold)),
              ),
              ListTile(
                title: Text(s.t('حد انحراف Trip Tank', 'Trip Tank Tolerance')),
                trailing: Text('${lim.tripToleranceBbl} bbl', style: const TextStyle(color: NwdColors.cyan, fontWeight: FontWeight.bold)),
              ),
              ListTile(
                title: Text(s.t('نطاق السرعة الحلقية الآمن (AV)', 'Safe Annular Velocity Range')),
                trailing: Text('${lim.minAvFtMin.toInt()} – ${lim.maxAvFtMin.toInt()} ft/min', style: const TextStyle(color: NwdColors.cyan)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tab 9: Interactive Wellbore Schematic (CustomPainter)
class WellSchematicScreen extends StatelessWidget {
  const WellSchematicScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final well = app.activeWell;
    final s = app.s;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: SectionCard(
        title: '${s.t("مخطط البئر التفاعلي", "Wellbore Schematic")} — ${well.name}',
        icon: Icons.architecture,
        child: SizedBox(
          height: 460,
          width: double.infinity,
          child: CustomPaint(
            painter: _WellborePainter(well),
          ),
        ),
      ),
    );
  }
}

class _WellborePainter extends CustomPainter {
  final WellModel well;
  _WellborePainter(this.well);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final topY = 24.0;
    final botY = size.height - 24.0;
    final h = botY - topY;
    final maxDepth = well.targetDepthFt > 0 ? well.targetDepthFt : 10000.0;
    double yFor(double d) => topY + (d.clamp(0, maxDepth) / maxDepth) * h;

    // Open hole
    final holePaint = Paint()..color = const Color(0xFF1E293B);
    canvas.drawRect(Rect.fromLTRB(cx - 42, topY, cx + 42, yFor(well.holeDepthFt)), holePaint);

    // Casing
    final shoeY = yFor(well.casingShoeFt);
    final csgPaint = Paint()
      ..color = NwdColors.amber
      ..strokeWidth = 5;
    canvas.drawLine(Offset(cx - 44, topY), Offset(cx - 44, shoeY), csgPaint);
    canvas.drawLine(Offset(cx + 44, topY), Offset(cx + 44, shoeY), csgPaint);

    // Drill Pipe & BHA
    final bitY = yFor(well.currentBitDepthFt);
    final bhaTopY = yFor((well.currentBitDepthFt - well.bhaLengthFt).clamp(0, maxDepth));
    final dpPaint = Paint()
      ..color = NwdColors.cyan
      ..strokeWidth = 6;
    canvas.drawLine(Offset(cx, topY), Offset(cx, bhaTopY), dpPaint);

    final bhaPaint = Paint()
      ..color = NwdColors.emerald
      ..strokeWidth = 14;
    canvas.drawLine(Offset(cx, bhaTopY), Offset(cx, bitY), bhaPaint);

    // Labels
    void label(String txt, double y, Color color) {
      final tp = TextPainter(
        text: TextSpan(text: txt, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx + 56, y - 8));
    }

    label('Surface (0 ft)', topY, NwdColors.textSecondary);
    label('Casing Shoe: ${well.casingShoeFt.toStringAsFixed(0)} ft', shoeY, NwdColors.amber);
    label('Bit: ${well.currentBitDepthFt.toStringAsFixed(0)} ft', bitY, NwdColors.emerald);
    label('TD: ${well.targetDepthFt.toStringAsFixed(0)} ft', botY, NwdColors.cyan);
  }

  @override
  bool shouldRepaint(covariant _WellborePainter oldDelegate) => true;
}

/// Tab 10: Shift Handover Journal
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  final _summaryCtrl = TextEditingController();
  String _shift = 'Day';
  String _cat = 'Drilling';

  @override
  void dispose() {
    _summaryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final well = app.activeWell;
    final s = app.s;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionCard(
          title: s.t('إضافة قيد في يوميات الوردية', 'New Shift Journal Entry'),
          icon: Icons.edit_note,
          child: Column(
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'Day', label: Text('نهاري Day')),
                      ButtonSegment(value: 'Night', label: Text('ليلي Night')),
                    ],
                    selected: {_shift},
                    onSelectionChanged: (v) => setState(() => _shift = v.first),
                  ),
                  DropdownButton<String>(
                    value: _cat,
                    items: const ['Drilling', 'Trip', 'Maintenance', 'Safety', 'Handover']
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) => setState(() => _cat = v ?? 'Drilling'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _summaryCtrl,
                maxLines: 3,
                decoration: InputDecoration(labelText: s.t('تفاصيل الوردية والتسليم', 'Shift Operations & Handover Notes')),
              ),
              const SizedBox(height: 10),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: ElevatedButton.icon(
                  onPressed: !app.canEditActiveWell
                      ? null
                      : () {
                          if (_summaryCtrl.text.trim().isEmpty) return;
                          final list = List<JournalEntry>.from(well.journal)
                            ..insert(
                              0,
                              JournalEntry(
                                id: 'j_${DateTime.now().millisecondsSinceEpoch}',
                                timestamp: DateTime.now(),
                                shift: _shift,
                                authorName: app.currentUser.displayName,
                                authorRole: app.currentUser.role.key,
                                category: _cat,
                                depthFt: well.currentBitDepthFt,
                                summary: _summaryCtrl.text.trim(),
                              ),
                            );
                          app.updateActiveWell(well.copyWith(journal: list), auditAction: 'ADD_JOURNAL');
                          _summaryCtrl.clear();
                        },
                  icon: const Icon(Icons.save),
                  label: Text(s.t('حفظ القيد', 'Save Entry')),
                ),
              ),
            ],
          ),
        ),
        SectionCard(
          title: s.t('سجل اليوميات (${well.journal.length})', 'Shift Journal Log (${well.journal.length})'),
          icon: Icons.menu_book,
          child: Column(
            children: well.journal.map((j) {
              return ListTile(
                leading: Chip(label: Text(j.shift)),
                title: Text('[${j.category}] ${j.summary}'),
                subtitle: Text('${j.authorName} (${j.authorRole}) • Depth: ${j.depthFt.toStringAsFixed(0)} ft'),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }
}
