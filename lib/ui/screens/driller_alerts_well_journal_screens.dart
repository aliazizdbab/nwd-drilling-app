import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:nwd_drilling_app/core/engineering/drilling_equations.dart';
import 'package:nwd_drilling_app/core/models/drilling_models.dart';
import 'package:nwd_drilling_app/core/services/export_service.dart';
import 'package:nwd_drilling_app/core/state/app_state.dart';
import 'package:nwd_drilling_app/ui/theme/nwd_theme.dart';

/// Tab 7: Driller Screen + Fullscreen Large Driller HUD (22 Telemetry Gauges) + Supervisor Settings
class DrillerHudScreen extends StatefulWidget {
  const DrillerHudScreen({super.key});

  @override
  State<DrillerHudScreen> createState() => _DrillerHudScreenState();
}

class _DrillerHudScreenState extends State<DrillerHudScreen> {
  String _flowCheckStatus = 'Static (ثابت)';
  final List<String> _events = [];

  void _logEvent(BuildContext context, String msg) {
    setState(() => _events.insert(0, '${TimeOfDay.now().format(context)} — $msg'));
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
          title: s.t('شاشة الحفار — غرفة التحكم اللحظية', 'Driller Control Room'),
          icon: Icons.monitor,
          trailing: Wrap(
            spacing: 8,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: NwdColors.cyan, foregroundColor: NwdColors.bg),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LargeDrillerHudScreen())),
                icon: const Icon(Icons.fullscreen, size: 18),
                label: Text(s.t('شاشة الحفار الكبيرة', 'Large HUD')),
              ),
              if (app.canEditActiveWellSpecs)
                OutlinedButton.icon(
                  onPressed: () => _showSupervisorSettings(context, app),
                  icon: const Icon(Icons.settings, size: 18),
                  label: Text(s.t('إعدادات المشرف', 'Supervisor')),
                ),
            ],
          ),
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
                        : (_) {
                            app.updateActiveWell(well.copyWith(currentOperation: op), auditAction: 'SET_OP_$op');
                            _logEvent(context, 'Mode → $op');
                          },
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
                  MetricTile(label: 'Est Hook Load', value: well.estimatedHookLoadKlb.toStringAsFixed(1), unit: 'klb'),
                  MetricTile(label: 'SPP / ECD', value: '${well.sppBreakdown.totalSppPsi.toStringAsFixed(0)} / ${well.ecdPpg.toStringAsFixed(2)}', unit: 'psi'),
                  MetricTile(label: 'Stands Out / Run', value: '${well.standsOut} / #${well.bitRunNo}', unit: 'STD'),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    onPressed: !canEdit
                        ? null
                        : () {
                            app.drillerMoveDepth(well.standLengthFt, -1, '+Stand');
                            _logEvent(context, '+Stand (RIH)');
                          },
                    icon: const Icon(Icons.arrow_downward),
                    label: Text(s.t('+ ستاند (نزول)', '+ Stand')),
                  ),
                  ElevatedButton.icon(
                    onPressed: !canEdit
                        ? null
                        : () {
                            app.drillerMoveDepth(-well.standLengthFt, 1, '-Stand');
                            _logEvent(context, '-Stand (POOH)');
                          },
                    icon: const Icon(Icons.arrow_upward),
                    label: Text(s.t('− ستاند (سحب)', '- Stand')),
                  ),
                  OutlinedButton(
                    onPressed: !canEdit
                        ? null
                        : () {
                            app.drillerMoveDepth(31.0, 0, '+Joint');
                            _logEvent(context, '+Joint');
                          },
                    child: Text(s.t('+ جوينت', '+ Joint')),
                  ),
                  OutlinedButton(
                    onPressed: !canEdit
                        ? null
                        : () {
                            app.drillerMoveDepth(-31.0, 0, '-Joint');
                            _logEvent(context, '-Joint');
                          },
                    child: Text(s.t('− جوينت', '- Joint')),
                  ),
                  if (app.canUndoDrillerMove && canEdit)
                    OutlinedButton.icon(
                      onPressed: () {
                        app.undoDrillerMove();
                        _logEvent(context, 'Undo last movement');
                      },
                      icon: const Icon(Icons.undo, size: 18),
                      label: Text(s.t('تراجع', 'Undo')),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: NwdColors.emerald, foregroundColor: Colors.white),
                    onPressed: () {
                      setState(() => _flowCheckStatus = 'Static (ثابت)');
                      _logEvent(context, 'Flow Check: STATIC');
                    },
                    icon: const Icon(Icons.check_circle),
                    label: Text(s.t('Flow Check: ثابت', 'Flow Check: Static')),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: NwdColors.red, foregroundColor: Colors.white),
                    onPressed: () {
                      HapticFeedback.heavyImpact();
                      SystemSound.play(SystemSoundType.alert);
                      setState(() => _flowCheckStatus = 'FLOWING! (يتدفق)');
                      _logEvent(context, 'ALARM: WELL FLOWING!');
                    },
                    icon: const Icon(Icons.warning),
                    label: Text(s.t('Flow Check: يتدفق!', 'Flow Check: Flowing!')),
                  ),
                  OutlinedButton(
                    onPressed: !canEdit
                        ? null
                        : () => app.updateActiveWell(well.copyWith(baselinePitVolBbl: well.actualPitVolBbl), auditAction: 'SET_PIT_BASELINE'),
                    child: Text(s.t('ضبط أساس الحوض', 'Zero Pit Diff')),
                  ),
                  Chip(label: Text(_flowCheckStatus)),
                ],
              ),
            ],
          ),
        ),
        SectionCard(
          title: s.t('آخر أحداث الحفار', 'Recent Driller Events'),
          icon: Icons.event_note,
          trailing: ElevatedButton.icon(
            onPressed: () => ExportService.printOrShareWellPdf(app.activeRig, well),
            icon: const Icon(Icons.picture_as_pdf, size: 18),
            label: const Text('PDF'),
          ),
          child: _events.isEmpty
              ? Text(s.t('لا توجد أحداث مسجلة في هذه الجلسة.', 'No session events yet.'), style: const TextStyle(color: NwdColors.textSecondary))
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: _events.take(20).map((e) => Padding(padding: const EdgeInsets.symmetric(vertical: 3), child: Text('• $e'))).toList(),
                ),
        ),
      ],
    );
  }

  void _showSupervisorSettings(BuildContext context, AppState app) {
    final w = app.activeWell;
    String rigSys = w.rigSystem;
    final blkCtrl = TextEditingController(text: w.blockWeightKlb.toStringAsFixed(1));
    final tdCtrl = TextEditingController(text: w.topDriveWeightKlb.toStringAsFixed(1));
    final kelCtrl = TextEditingController(text: w.kellyWeightKlb.toStringAsFixed(1));
    final adjCtrl = TextEditingController(text: w.hookLoadOffsetKlb.toStringAsFixed(1));
    final wobCtrl = TextEditingController(text: w.targetWobKlb.toStringAsFixed(1));

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(app.s.t('إعدادات المشرف ومعايرة الحفارة', 'Supervisor Rig Settings & Calibration')),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'Top Drive', label: Text('Top Drive')),
                      ButtonSegment(value: 'Kelly', label: Text('Kelly & Swivel')),
                    ],
                    selected: {rigSys},
                    onSelectionChanged: (v) => setDlg(() => rigSys = v.first),
                  ),
                  const SizedBox(height: 10),
                  TextField(controller: blkCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Traveling Block (klb)')),
                  const SizedBox(height: 8),
                  TextField(controller: tdCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Top Drive (klb)')),
                  const SizedBox(height: 8),
                  TextField(controller: kelCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Kelly & Swivel (klb)')),
                  const SizedBox(height: 8),
                  TextField(controller: adjCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Hook Load Offset (+/- klb)')),
                  const SizedBox(height: 8),
                  TextField(controller: wobCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Target WOB (klb)')),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () {
                      app.updateActiveWell(w.copyWith(bitRunNo: w.bitRunNo + 1), auditAction: 'NEW_BIT_RUN');
                      Navigator.pop(ctx);
                    },
                    icon: const Icon(Icons.new_releases),
                    label: Text('${app.s.t("بدء فأس جديد (Bit Run)", "Start New Bit Run")} #${w.bitRunNo + 1}'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(app.s.t('إلغاء', 'Cancel'))),
            ElevatedButton(
              onPressed: () {
                app.updateActiveWell(
                  w.copyWith(
                    rigSystem: rigSys,
                    blockWeightKlb: double.tryParse(blkCtrl.text) ?? w.blockWeightKlb,
                    topDriveWeightKlb: double.tryParse(tdCtrl.text) ?? w.topDriveWeightKlb,
                    kellyWeightKlb: double.tryParse(kelCtrl.text) ?? w.kellyWeightKlb,
                    hookLoadOffsetKlb: double.tryParse(adjCtrl.text) ?? w.hookLoadOffsetKlb,
                    targetWobKlb: double.tryParse(wobCtrl.text) ?? w.targetWobKlb,
                  ),
                  auditAction: 'UPDATE_SUPERVISOR_RIG_SETTINGS',
                );
                Navigator.pop(ctx);
              },
              child: Text(app.s.t('حفظ', 'Save')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fullscreen 22-Gauge Large Driller Control Room HUD (parity with dr_big_dlg in index (4).html)
class LargeDrillerHudScreen extends StatelessWidget {
  const LargeDrillerHudScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final well = app.activeWell;
    final spp = well.sppBreakdown;
    final maasp = DrillingEquations.hydrostaticPressurePsi(14.5 - well.mudWeightPpg, well.casingShoeFt);

    final gauges = [
      ('Bit Depth', well.currentBitDepthFt.toStringAsFixed(1), 'ft', NwdColors.cyan),
      ('Hole Depth (MD)', well.holeDepthFt.toStringAsFixed(1), 'ft', NwdColors.emerald),
      ('TVD', well.tvdFt.toStringAsFixed(1), 'ft', NwdColors.cyan),
      ('Rem Stands → TD', well.remainingStandsToTd.toStringAsFixed(1), 'STD', NwdColors.amber),
      ('Stands Out', '${well.standsOut}', 'STD', NwdColors.textPrimary),
      ('Flow Rate', well.flowRateGpm.toStringAsFixed(0), 'GPM', NwdColors.emerald),
      ('Pump Speed', well.spm.toStringAsFixed(0), 'SPM', NwdColors.cyan),
      ('Total Bit RPM', well.totalBitRpm.toStringAsFixed(0), 'RPM', NwdColors.amber),
      ('Surface RPM', well.surfaceRpm.toStringAsFixed(0), 'RPM', NwdColors.textPrimary),
      ('Mud Weight', well.mudWeightPpg.toStringAsFixed(2), 'ppg', NwdColors.cyan),
      ('ECD', well.ecdPpg.toStringAsFixed(2), 'ppg', NwdColors.amber),
      ('Est SPP', spp.totalSppPsi.toStringAsFixed(0), 'psi', NwdColors.cyan),
      ('Bit ΔP', spp.bitLossPsi.toStringAsFixed(0), 'psi', NwdColors.emerald),
      ('Annular ΔP', spp.annularLossPsi.toStringAsFixed(0), 'psi', NwdColors.amber),
      ('Bottoms-Up', well.bottomsUpStrokes.toStringAsFixed(0), 'stk', NwdColors.emerald),
      ('Target / Act WOB', '${well.targetWobKlb.toStringAsFixed(0)} / ${well.actualWobKlb.toStringAsFixed(0)}', 'klb', NwdColors.amber),
      ('Est Hook Load', well.estimatedHookLoadKlb.toStringAsFixed(1), 'klb', NwdColors.cyan),
      ('Buoyed String', well.buoyedStringWeightKlb.toStringAsFixed(1), 'klb', NwdColors.emerald),
      ('Pit Vol / Diff', '${well.actualPitVolBbl.toStringAsFixed(1)} (${well.pitDiffBbl >= 0 ? "+" : ""}${well.pitDiffBbl.toStringAsFixed(1)})', 'bbl', well.pitDiffBbl.abs() >= well.alertLimits.maxPitGainBbl ? NwdColors.red : NwdColors.emerald),
      ('Bit TFA', well.tfaSqIn.toStringAsFixed(3), 'in²', NwdColors.textPrimary),
      ('Annular Vel (AV)', well.annularVelocityFtMin.toStringAsFixed(0), 'ft/min', NwdColors.cyan),
      ('Est MAASP (14.5 LOT)', maasp.toStringAsFixed(0), 'psi', NwdColors.red),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFF000C17),
      appBar: AppBar(
        backgroundColor: const Color(0xFF011525),
        title: Text('LARGE DRILLER HUD — ${app.activeRig.name} • ${well.name} (${well.currentOperation})'),
        actions: [
          if (app.canEditActiveWell) ...[
            TextButton.icon(onPressed: () => app.drillerMoveDepth(well.standLengthFt, -1, '+Stand'), icon: const Icon(Icons.arrow_downward), label: const Text('+STD')),
            TextButton.icon(onPressed: () => app.drillerMoveDepth(-well.standLengthFt, 1, '-Stand'), icon: const Icon(Icons.arrow_upward), label: const Text('-STD')),
            if (app.canUndoDrillerMove) IconButton(onPressed: app.undoDrillerMove, icon: const Icon(Icons.undo)),
          ],
        ],
      ),
      body: LayoutBuilder(
        builder: (ctx, c) {
          final cols = c.maxWidth > 1100 ? 5 : (c.maxWidth > 750 ? 4 : 2);
          return GridView.builder(
            padding: const EdgeInsets.all(14),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.9,
            ),
            itemCount: gauges.length,
            itemBuilder: (_, i) {
              final g = gauges[i];
              return MetricTile(label: g.$1, value: g.$2, unit: g.$3, accent: g.$4);
            },
          );
        },
      ),
    );
  }
}

/// Tab 8: Safety Alerts Center (All 14 Toggleable Safety Limits + Audio/Vibration Test)
class AlertsCenterScreen extends StatelessWidget {
  const AlertsCenterScreen({super.key});

  static const _ruleLabels = [
    ('flow', 'تدفق أثناء Flow Check', 'Flow Check Flowing'),
    ('pit', 'تغير حجم الأحواض (Pit Gain/Loss)', 'Pit Gain/Loss Limit'),
    ('hl', 'انحراف وزن الخطاف (Hook Load)', 'Hook Load Deviation'),
    ('spp', 'انحراف ضغط الضخ (SPP %)', 'SPP Deviation %'),
    ('still', 'زمن سكون السلسلة (Stuck Risk)', 'Static String Time'),
    ('fc_due', 'موعد فحص التدفق (Flow Check Due)', 'Flow Check Interval'),
    ('trip_fill', 'انحراف تعبئة Trip Tank', 'Trip Tank Tolerance'),
    ('shoe_prox', 'الاقتراب من حذاء الغلاف', 'Casing Shoe Proximity'),
    ('bottom_prox', 'الاقتراب من قاع البئر', 'Bottom Proximity'),
    ('pump_max', 'تجاوز سرعة المضخة القصوى', 'Max Pump SPM'),
    ('twob', 'تجاوز WOB المستهدف', 'Target WOB Limit'),
    ('tg', 'الاقتراب من العمق المستهدف TD', 'Target Depth Proximity'),
    ('av_min', 'انخفاض السرعة الحلقية AV', 'Min Annular Velocity'),
    ('av_max', 'ارتفاع السرعة الحلقية AV', 'Max Annular Velocity'),
  ];

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final well = app.activeWell;
    final lim = well.alertLimits;
    final s = app.s;
    final canEdit = app.canEditActiveWellSpecs;

    final activeWarnings = <String>[];
    if (lim.isRuleOn('av_min') && well.annularVelocityFtMin < lim.minAvFtMin) {
      activeWarnings.add(s.t('السرعة الحلقية AV أقل من الحد الأدنى (${lim.minAvFtMin} ft/min)', 'AV below min limit'));
    }
    if (lim.isRuleOn('av_max') && well.annularVelocityFtMin > lim.maxAvFtMin) {
      activeWarnings.add(s.t('السرعة الحلقية AV أعلى من الحد الأقصى (${lim.maxAvFtMin} ft/min)', 'AV exceeds max limit'));
    }
    if (lim.isRuleOn('pump_max') && well.spm > lim.maxPumpSpm) {
      activeWarnings.add(s.t('سرعة المضخة SPM تجاوزت الحد الأقصى (${lim.maxPumpSpm})', 'Pump SPM above max'));
    }
    if (lim.isRuleOn('shoe_prox') && (well.currentBitDepthFt - well.casingShoeFt).abs() <= lim.shoeProximityFt) {
      activeWarnings.add(s.t('الدقاق قريب من حذاء الغلاف (${lim.shoeProximityFt.toInt()} ft)', 'Bit near Casing Shoe!'));
    }
    if (lim.isRuleOn('pit') && well.pitDiffBbl.abs() >= lim.maxPitGainBbl) {
      activeWarnings.add(s.t('تغير الحوض تجاوز حد الأمان (${lim.maxPitGainBbl} bbl)!', 'Pit Gain/Loss exceeded limit!'));
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionCard(
          title: s.t('التنبيهات النشطة الآن (${activeWarnings.length})', 'Active Safety Alerts (${activeWarnings.length})'),
          icon: Icons.notifications_active,
          trailing: Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () {
                  SystemSound.play(SystemSoundType.click);
                  HapticFeedback.mediumImpact();
                },
                icon: const Icon(Icons.volume_up, size: 16),
                label: Text(s.t('تجربة تحذير', 'Test Warn')),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: NwdColors.red, foregroundColor: Colors.white),
                onPressed: () {
                  SystemSound.play(SystemSoundType.alert);
                  HapticFeedback.heavyImpact();
                },
                icon: const Icon(Icons.campaign, size: 16),
                label: Text(s.t('تجربة خطر', 'Test Alarm')),
              ),
            ],
          ),
          child: activeWarnings.isEmpty
              ? Row(children: [
                  const Icon(Icons.verified, color: NwdColors.emerald),
                  const SizedBox(width: 8),
                  Text(s.t('جميع مؤشرات البئر ضمن حدود الأمان القياسية.', 'All well parameters within safe limits.'),
                      style: const TextStyle(color: NwdColors.emerald)),
                ])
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
          title: s.t('حدود الأمان (أزرار +/- سريعة)', 'Safety Threshold Limits (+/-)'),
          icon: Icons.tune,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _limitStepper('Pit Gain (bbl)', lim.maxPitGainBbl, 0.5, canEdit, (v) => app.updateActiveWell(well.copyWith(alertLimits: lim.copyWith(maxPitGainBbl: v.clamp(1, 50))))),
              _limitStepper('Trip Tol (bbl)', lim.tripToleranceBbl, 0.5, canEdit, (v) => app.updateActiveWell(well.copyWith(alertLimits: lim.copyWith(tripToleranceBbl: v.clamp(0.5, 10))))),
              _limitStepper('Min AV (ft/m)', lim.minAvFtMin, 10, canEdit, (v) => app.updateActiveWell(well.copyWith(alertLimits: lim.copyWith(minAvFtMin: v.clamp(40, 200))))),
              _limitStepper('Max AV (ft/m)', lim.maxAvFtMin, 10, canEdit, (v) => app.updateActiveWell(well.copyWith(alertLimits: lim.copyWith(maxAvFtMin: v.clamp(140, 400))))),
              _limitStepper('Max SPM', lim.maxPumpSpm, 5, canEdit, (v) => app.updateActiveWell(well.copyWith(alertLimits: lim.copyWith(maxPumpSpm: v.clamp(60, 180))))),
              _limitStepper('Shoe Prox (ft)', lim.shoeProximityFt, 25, canEdit, (v) => app.updateActiveWell(well.copyWith(alertLimits: lim.copyWith(shoeProximityFt: v.clamp(25, 500))))),
            ],
          ),
        ),
        SectionCard(
          title: s.t('قواعد التنبيه الـ 14 (تفعيل / إيقاف فردي)', 'All 14 Safety Rules'),
          icon: Icons.rule,
          trailing: canEdit
              ? Wrap(spacing: 6, children: [
                  TextButton(
                    onPressed: () => app.updateActiveWell(well.copyWith(alertLimits: lim.copyWith(enabledRules: {for (final r in _ruleLabels) r.$1: true}))),
                    child: Text(s.t('تفعيل الكل', 'Enable All')),
                  ),
                  TextButton(
                    onPressed: () => app.updateActiveWell(well.copyWith(alertLimits: lim.copyWith(enabledRules: {for (final r in _ruleLabels) r.$1: false}))),
                    child: Text(s.t('إيقاف الكل', 'Disable All')),
                  ),
                ])
              : null,
          child: Column(
            children: _ruleLabels.map((r) {
              final on = lim.isRuleOn(r.$1);
              return SwitchListTile(
                dense: true,
                title: Text(app.isArabic ? r.$2 : r.$3),
                value: on,
                onChanged: !canEdit
                    ? null
                    : (v) {
                        final next = Map<String, bool>.from(lim.enabledRules)..[r.$1] = v;
                        app.updateActiveWell(well.copyWith(alertLimits: lim.copyWith(enabledRules: next)));
                      },
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _limitStepper(String label, double val, double step, bool enabled, void Function(double) onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: NwdColors.bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: NwdColors.border)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: const TextStyle(color: NwdColors.textSecondary, fontSize: 12)),
          IconButton(visualDensity: VisualDensity.compact, onPressed: enabled ? () => onChanged(val - step) : null, icon: const Icon(Icons.remove_circle_outline, size: 18)),
          Text(val.toStringAsFixed(step < 1 ? 1 : 0), style: const TextStyle(color: NwdColors.cyan, fontWeight: FontWeight.bold)),
          IconButton(visualDensity: VisualDensity.compact, onPressed: enabled ? () => onChanged(val + step) : null, icon: const Icon(Icons.add_circle_outline, size: 18)),
        ],
      ),
    );
  }
}

/// Tab 9: Interactive Zoomable Wellbore Schematic (Full Well / Bottom Zoom / BHA Detail)
class WellSchematicScreen extends StatefulWidget {
  const WellSchematicScreen({super.key});

  @override
  State<WellSchematicScreen> createState() => _WellSchematicScreenState();
}

class _WellSchematicScreenState extends State<WellSchematicScreen> {
  int _mode = 0; // 0 = Full Well, 1 = Bottom Zoom, 2 = BHA Detail

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final well = app.activeWell;
    final s = app.s;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionCard(
          title: '${s.t("مخطط البئر التفاعلي", "Interactive Wellbore Schematic")} — ${well.name}',
          icon: Icons.architecture,
          trailing: SegmentedButton<int>(
            segments: [
              ButtonSegment(value: 0, label: Text(s.t('كامل البئر', 'Full Well'))),
              ButtonSegment(value: 1, label: Text(s.t('القاع (تكبير)', 'Bottom'))),
              ButtonSegment(value: 2, label: Text(s.t('تفصيل BHA', 'BHA'))),
            ],
            selected: {_mode},
            onSelectionChanged: (v) => setState(() => _mode = v.first),
          ),
          child: SizedBox(
            height: 480,
            width: double.infinity,
            child: CustomPaint(painter: _WellborePainter(well, _mode)),
          ),
        ),
      ],
    );
  }
}

class _WellborePainter extends CustomPainter {
  final WellModel well;
  final int mode;
  _WellborePainter(this.well, this.mode);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.36;
    const topY = 24.0;
    final botY = size.height - 24.0;
    final h = botY - topY;

    if (mode == 2) {
      // BHA Detail View (Bottom-up schematic stack)
      final totalLen = well.bhaLengthFt > 0 ? well.bhaLengthFt : 100.0;
      double curY = botY;
      final colors = [NwdColors.emerald, NwdColors.cyan, NwdColors.amber, const Color(0xFFA855F7), const Color(0xFF38BDF8)];
      for (int i = 0; i < well.bha.length; i++) {
        final c = well.bha[i];
        final segH = ((c.totalLengthFt / totalLen) * h).clamp(24.0, h * 0.45);
        final rectTop = (curY - segH).clamp(topY, botY);
        final halfW = (c.odIn * 4.5).clamp(16.0, 44.0);
        final color = colors[i % colors.length];
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTRB(cx - halfW, rectTop + 2, cx + halfW, curY - 2), const Radius.circular(4)),
          Paint()..color = color.withValues(alpha: 0.75),
        );
        final tp = TextPainter(
          text: TextSpan(
            text: '${c.qty}x ${c.name}  (${c.odIn}" OD • ${c.totalLengthFt.toStringAsFixed(1)} ft)',
            style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(cx + 56, (rectTop + curY) / 2 - 7));
        curY = rectTop;
      }
      return;
    }

    final minDepth = mode == 1 ? (well.currentBitDepthFt - 1500).clamp(0.0, well.currentBitDepthFt) : 0.0;
    final maxDepth = mode == 1
        ? (well.holeDepthFt + 300).clamp(minDepth + 500, well.targetDepthFt + 500)
        : (well.targetDepthFt > 0 ? well.targetDepthFt : 10000.0);
    double yFor(double d) => topY + (((d - minDepth) / (maxDepth - minDepth)).clamp(0.0, 1.0)) * h;

    // Formation background & Cement behind casing
    final shoeY = yFor(well.casingShoeFt);
    if (well.casingShoeFt >= minDepth) {
      final cemPaint = Paint()..color = const Color(0xFF475569).withValues(alpha: 0.45);
      canvas.drawRect(Rect.fromLTRB(cx - 58, topY, cx - 44, shoeY), cemPaint);
      canvas.drawRect(Rect.fromLTRB(cx + 44, topY, cx + 58, shoeY), cemPaint);
    }

    // Open hole
    canvas.drawRect(Rect.fromLTRB(cx - 42, topY, cx + 42, yFor(well.holeDepthFt)), Paint()..color = const Color(0xFF1E293B));

    // Casing
    if (well.casingShoeFt >= minDepth) {
      final csgPaint = Paint()..color = NwdColors.amber..strokeWidth = 5;
      canvas.drawLine(Offset(cx - 44, topY), Offset(cx - 44, shoeY), csgPaint);
      canvas.drawLine(Offset(cx + 44, topY), Offset(cx + 44, shoeY), csgPaint);
    }

    // Drill Pipe & BHA
    final bitY = yFor(well.currentBitDepthFt);
    final bhaTopY = yFor((well.currentBitDepthFt - well.bhaLengthFt).clamp(minDepth, maxDepth));
    canvas.drawLine(Offset(cx, topY), Offset(cx, bhaTopY), Paint()..color = NwdColors.cyan..strokeWidth = 6);
    canvas.drawLine(Offset(cx, bhaTopY), Offset(cx, bitY), Paint()..color = NwdColors.emerald..strokeWidth = 14);

    void label(String txt, double y, Color color) {
      final tp = TextPainter(text: TextSpan(text: txt, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)), textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, Offset(cx + 68, y - 8));
    }

    label('${minDepth.toStringAsFixed(0)} ft', topY, NwdColors.textSecondary);
    if (well.casingShoeFt >= minDepth && well.casingShoeFt <= maxDepth) {
      label('Casing Shoe: ${well.casingShoeFt.toStringAsFixed(0)} ft', shoeY, NwdColors.amber);
    }
    label('BHA Top: ${(well.currentBitDepthFt - well.bhaLengthFt).toStringAsFixed(0)} ft', bhaTopY, NwdColors.cyan);
    label('Bit: ${well.currentBitDepthFt.toStringAsFixed(0)} ft', bitY, NwdColors.emerald);
    label('Hole / TD: ${well.holeDepthFt.toStringAsFixed(0)} / ${well.targetDepthFt.toStringAsFixed(0)} ft', botY, NwdColors.textSecondary);
  }

  @override
  bool shouldRepaint(covariant _WellborePainter old) => true;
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
