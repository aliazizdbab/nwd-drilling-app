import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nwd_drilling_app/core/engineering/drilling_equations.dart';
import 'package:nwd_drilling_app/core/models/drilling_models.dart';
import 'package:nwd_drilling_app/core/state/app_state.dart';
import 'package:nwd_drilling_app/core/units/unit_converter.dart';
import 'package:nwd_drilling_app/ui/theme/nwd_theme.dart';

/// Tab 4: Capacities, Pump & Hydraulics Screen
class HydraulicsScreen extends StatelessWidget {
  const HydraulicsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final well = app.activeWell;
    final u = app.unitSystem;
    final s = app.s;
    final canEdit = app.canEditActiveWellSpecs;

    final hhp = DrillingEquations.bitHydraulicHorsepower(
      bitPressureDropPsi: well.bitPressureDropPsi,
      flowRateGpm: well.flowRateGpm,
    );
    final hsi = DrillingEquations.hsi(bitHhp: hhp, bitSizeIn: well.holeSizeIn);
    final impact = DrillingEquations.jetImpactForceLbf(
      flowRateGpm: well.flowRateGpm,
      mudWeightPpg: well.mudWeightPpg,
      bitPressureDropPsi: well.bitPressureDropPsi,
    );
    final jetVel = DrillingEquations.nozzleVelocityFtPerSec(
      flowRateGpm: well.flowRateGpm,
      tfaSqIn: well.tfaSqIn,
    );
    final av = well.annularVelocityFtMin;
    final avStatusColor = av < well.alertLimits.minAvFtMin
        ? NwdColors.amber
        : (av > well.alertLimits.maxAvFtMin ? NwdColors.red : NwdColors.emerald);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            MetricTile(label: s.t('إنتاج المضخة', 'Pump Output'), value: well.pumpOutputBblPerStk.toStringAsFixed(4), unit: 'bbl/stk'),
            MetricTile(label: s.t('معدل التدفق', 'Flow Rate'), value: UnitConverter.flowRate(well.flowRateGpm, u).toStringAsFixed(1), unit: UnitConverter.flowRateUnit(u), accent: NwdColors.emerald),
            MetricTile(label: s.t('السرعة الحلقية AV', 'Annular Vel'), value: UnitConverter.velocity(av, u).toStringAsFixed(1), unit: UnitConverter.velocityUnit(u), accent: avStatusColor),
            MetricTile(label: 'ECD', value: UnitConverter.mudWeight(well.ecdPpg, u).toStringAsFixed(2), unit: UnitConverter.mudWeightUnit(u), accent: NwdColors.amber),
            MetricTile(label: s.t('فقدان ضغط الدقاق', 'Bit ΔP'), value: UnitConverter.pressure(well.bitPressureDropPsi, u).toStringAsFixed(0), unit: UnitConverter.pressureUnit(u)),
            MetricTile(label: 'TFA / Jet Vel', value: '${well.tfaSqIn.toStringAsFixed(3)} / ${jetVel.toStringAsFixed(0)}', unit: 'in² / ft/s'),
            MetricTile(label: 'HHP / HSI', value: '${hhp.toStringAsFixed(0)} / ${hsi.toStringAsFixed(2)}', unit: 'hp', accent: NwdColors.emerald),
            MetricTile(label: s.t('قوة الصدم', 'Impact Force'), value: impact.toStringAsFixed(0), unit: 'lbf'),
          ],
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: s.t('الحجوم والأشواط (Volumes & Strokes)', 'Volumes & Circulation Strokes'),
          icon: Icons.water,
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              MetricTile(label: s.t('سعة المواسير', 'String Vol'), value: UnitConverter.volume(well.stringVolumeBbl, u).toStringAsFixed(1), unit: UnitConverter.volumeUnit(u)),
              MetricTile(label: s.t('سعة الحلقي', 'Annular Vol'), value: UnitConverter.volume(well.annularVolumeBbl, u).toStringAsFixed(1), unit: UnitConverter.volumeUnit(u)),
              MetricTile(label: 'Surface → Bit', value: well.surfaceToBitStrokes.toStringAsFixed(0), unit: 'stk', accent: NwdColors.amber),
              MetricTile(label: 'Bottoms-Up', value: well.bottomsUpStrokes.toStringAsFixed(0), unit: 'stk', accent: NwdColors.emerald),
              MetricTile(label: s.t('دوران كامل', 'Full Circ'), value: well.totalCircStrokes.toStringAsFixed(0), unit: 'stk', accent: NwdColors.cyan),
            ],
          ),
        ),
        SectionCard(
          title: s.t('إعدادات المضخة والطين والهيدروليكا', 'Pump, Mud & Washout Parameters'),
          icon: Icons.tune,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Quick Washout Buttons
              Wrap(
                spacing: 8,
                children: [0.0, 5.0, 10.0, 15.0, 20.0].map((w) {
                  final sel = well.washoutPct == w;
                  return ChoiceChip(
                    label: Text('Washout +${w.toInt()}%'),
                    selected: sel,
                    onSelected: !canEdit
                        ? null
                        : (_) => app.updateActiveWell(well.copyWith(washoutPct: w), auditAction: 'SET_WASHOUT'),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _paramStepper(
                    label: 'SPM',
                    value: well.spm,
                    step: 5,
                    enabled: app.canEditActiveWell,
                    onChanged: (v) => app.updateActiveWell(well.copyWith(spm: v.clamp(0, 160)), auditAction: 'SET_SPM'),
                  ),
                  _paramStepper(
                    label: 'MW (ppg)',
                    value: well.mudWeightPpg,
                    step: 0.2,
                    enabled: canEdit,
                    onChanged: (v) => app.updateActiveWell(well.copyWith(mudWeightPpg: v.clamp(8.3, 22.0)), auditAction: 'SET_MW'),
                  ),
                  _paramStepper(
                    label: 'Liner (in)',
                    value: well.linerIn,
                    step: 0.5,
                    enabled: canEdit,
                    onChanged: (v) => app.updateActiveWell(well.copyWith(linerIn: v.clamp(4.0, 8.0)), auditAction: 'SET_LINER'),
                  ),
                  _paramStepper(
                    label: 'PV (cP)',
                    value: well.pvCp,
                    step: 2,
                    enabled: canEdit,
                    onChanged: (v) => app.updateActiveWell(well.copyWith(pvCp: v.clamp(1, 80)), auditAction: 'SET_PV'),
                  ),
                  _paramStepper(
                    label: 'YP',
                    value: well.ypLbf100,
                    step: 2,
                    enabled: canEdit,
                    onChanged: (v) => app.updateActiveWell(well.copyWith(ypLbf100: v.clamp(1, 60)), auditAction: 'SET_YP'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _paramStepper({
    required String label,
    required double value,
    required double step,
    required bool enabled,
    required void Function(double) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: NwdColors.bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: NwdColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: const TextStyle(color: NwdColors.textSecondary)),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: enabled ? () => onChanged(value - step) : null,
            icon: const Icon(Icons.remove_circle_outline, size: 18),
          ),
          Text(value.toStringAsFixed(step < 1 ? 1 : 0), style: const TextStyle(fontWeight: FontWeight.bold, color: NwdColors.cyan)),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: enabled ? () => onChanged(value + step) : null,
            icon: const Icon(Icons.add_circle_outline, size: 18),
          ),
        ],
      ),
    );
  }
}

/// Tab 5: Trip Sheet (Trip Tank Monitor)
class TripSheetScreen extends StatefulWidget {
  const TripSheetScreen({super.key});

  @override
  State<TripSheetScreen> createState() => _TripSheetScreenState();
}

class _TripSheetScreenState extends State<TripSheetScreen> {
  String _direction = 'POOH';
  bool _closedEnd = false;
  final _measuredCtrl = TextEditingController(text: '0.65');

  @override
  void dispose() {
    _measuredCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final well = app.activeWell;
    final s = app.s;

    final dispPerFt = _closedEnd
        ? DrillingEquations.closedEndDisplacementBblPerFt(well.dpOdIn)
        : DrillingEquations.steelDisplacementFromWeightBblPerFt(well.dpWeightLbFt);
    final expPerStand = dispPerFt * well.standLengthFt;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionCard(
          title: s.t('إعداد وتسجيل الـ Trip Sheet', 'Trip Sheet (Trip Tank)'),
          icon: Icons.swap_vert_circle,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'POOH', label: Text('POOH (سحب)')),
                  ButtonSegment(value: 'RIH', label: Text('RIH (نزول)')),
                ],
                selected: {_direction},
                onSelectionChanged: (v) => setState(() => _direction = v.first),
              ),
              FilterChip(
                label: Text(_closedEnd ? s.t('مغلق (Closed End)', 'Closed End') : s.t('مفتوح (Open End)', 'Open End')),
                selected: _closedEnd,
                onSelected: (v) => setState(() => _closedEnd = v),
              ),
              Chip(label: Text('${s.t("المتوقع/ستاند", "Exp/Std")}: ${expPerStand.toStringAsFixed(2)} bbl')),
              SizedBox(
                width: 140,
                child: TextField(
                  controller: _measuredCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: s.t('المقاس (bbl)', 'Measured bbl')),
                ),
              ),
              ElevatedButton.icon(
                onPressed: !app.canEditActiveWell
                    ? null
                    : () {
                        final m = double.tryParse(_measuredCtrl.text) ?? expPerStand;
                        final prevExp = well.tripSheet.isEmpty ? 0.0 : well.tripSheet.last.expectedCumBbl;
                        final prevMeas = well.tripSheet.isEmpty ? 0.0 : well.tripSheet.last.measuredCumBbl;
                        final list = List<TripEntry>.from(well.tripSheet)
                          ..add(TripEntry(
                            standNo: well.tripSheet.length + 1,
                            direction: _direction,
                            expectedCumBbl: prevExp + expPerStand,
                            measuredCumBbl: prevMeas + m,
                            timestamp: DateTime.now(),
                          ));
                        app.updateActiveWell(well.copyWith(tripSheet: list), auditAction: 'ADD_TRIP_STAND');
                      },
                icon: const Icon(Icons.add),
                label: Text(s.t('+ ستاند', '+ Stand')),
              ),
              if (well.tripSheet.isNotEmpty && app.canEditActiveWell)
                OutlinedButton(
                  onPressed: () {
                    final list = List<TripEntry>.from(well.tripSheet)..removeLast();
                    app.updateActiveWell(well.copyWith(tripSheet: list), auditAction: 'UNDO_TRIP_STAND');
                  },
                  child: const Text('↩'),
                ),
            ],
          ),
        ),
        SectionCard(
          title: s.t('سجل مقارنة الـ Trip Tank (تنبيه عند انحراف > ${well.alertLimits.tripToleranceBbl} bbl)', 'Trip Tank Log'),
          icon: Icons.table_chart,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('STD')),
                DataColumn(label: Text('Dir')),
                DataColumn(label: Text('Exp Cum (bbl)')),
                DataColumn(label: Text('Meas Cum (bbl)')),
                DataColumn(label: Text('Diff (bbl)')),
              ],
              rows: well.tripSheet.reversed.map((e) {
                final alarm = e.diffBbl.abs() >= well.alertLimits.tripToleranceBbl;
                return DataRow(cells: [
                  DataCell(Text('${e.standNo}')),
                  DataCell(Text(e.direction)),
                  DataCell(Text(e.expectedCumBbl.toStringAsFixed(2))),
                  DataCell(Text(e.measuredCumBbl.toStringAsFixed(2))),
                  DataCell(Text(
                    '${e.diffBbl >= 0 ? "+" : ""}${e.diffBbl.toStringAsFixed(2)}',
                    style: TextStyle(
                      color: alarm ? NwdColors.red : NwdColors.emerald,
                      fontWeight: FontWeight.bold,
                    ),
                  )),
                ]);
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tab 6: Pump Timer & Live Stroke Counter
class PumpTimerScreen extends StatefulWidget {
  const PumpTimerScreen({super.key});

  @override
  State<PumpTimerScreen> createState() => _PumpTimerScreenState();
}

class _PumpTimerScreenState extends State<PumpTimerScreen> {
  Timer? _timer;
  bool _running = false;
  DateTime? _startTime;
  double _strokes = 0.0;
  double _targetStrokes = 1500.0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toggle(AppState app) {
    if (_running) {
      _timer?.cancel();
      final well = app.activeWell;
      final vol = _strokes * well.pumpOutputBblPerStk;
      final prevCum = well.pumpLogs.isEmpty ? 0.0 : well.pumpLogs.last.cumVolumeBbl;
      final logs = List<PumpLogEntry>.from(well.pumpLogs)
        ..add(PumpLogEntry(
          startTime: _startTime ?? DateTime.now(),
          endTime: DateTime.now(),
          spm: well.spm,
          strokes: _strokes,
          volumeBbl: vol,
          cumVolumeBbl: prevCum + vol,
        ));
      app.updateActiveWell(well.copyWith(pumpLogs: logs), auditAction: 'LOG_PUMP_SESSION');
      setState(() => _running = false);
    } else {
      _startTime = DateTime.now();
      _running = true;
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        final spm = context.read<AppState>().activeWell.spm;
        setState(() => _strokes += spm / 60.0);
      });
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final well = app.activeWell;
    final s = app.s;

    final pumpedBbl = _strokes * well.pumpOutputBblPerStk;
    final remainingStk = (_targetStrokes - _strokes).clamp(0.0, double.infinity);
    final etaMin = DrillingEquations.minutesForStrokes(remainingStk, well.spm);
    final progress = _targetStrokes > 0 ? (_strokes / _targetStrokes).clamp(0.0, 1.0) : 0.0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionCard(
          title: s.t('مؤقت الضخ وعداد الأشواط الحي', 'Live Pump Timer & Stroke Counter'),
          icon: Icons.timer,
          child: Column(
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  MetricTile(label: s.t('الأشواط الحالية', 'Current Strokes'), value: _strokes.toStringAsFixed(0), unit: 'stk'),
                  MetricTile(label: s.t('الهدف', 'Target'), value: _targetStrokes.toStringAsFixed(0), unit: 'stk', accent: NwdColors.amber),
                  MetricTile(label: s.t('الحجم المضخوخ', 'Pumped Vol'), value: pumpedBbl.toStringAsFixed(1), unit: 'bbl', accent: NwdColors.emerald),
                  MetricTile(label: s.t('الوقت المتبقي', 'ETA'), value: etaMin.toStringAsFixed(1), unit: 'min'),
                ],
              ),
              const SizedBox(height: 14),
              LinearProgressIndicator(value: progress, minHeight: 10, color: NwdColors.cyan, backgroundColor: NwdColors.bg),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _running ? NwdColors.red : NwdColors.emerald,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => _toggle(app),
                    icon: Icon(_running ? Icons.stop : Icons.play_arrow),
                    label: Text(_running ? s.t('إيقاف وتسجيل', 'Stop & Log') : s.t('تشغيل الضخ', 'Start Pump')),
                  ),
                  OutlinedButton(
                    onPressed: () => setState(() => _targetStrokes = well.bottomsUpStrokes),
                    child: Text('Bottoms-Up (${well.bottomsUpStrokes.toStringAsFixed(0)})'),
                  ),
                  OutlinedButton(
                    onPressed: () => setState(() => _targetStrokes = well.totalCircStrokes),
                    child: Text('${s.t("دوران كامل", "Full Circ")} (${well.totalCircStrokes.toStringAsFixed(0)})'),
                  ),
                  OutlinedButton(
                    onPressed: () => setState(() => _strokes = 0),
                    child: Text(s.t('تصفير العداد', 'Reset')),
                  ),
                ],
              ),
            ],
          ),
        ),
        SectionCard(
          title: s.t('سجل جلسات الضخ', 'Pump Session Log'),
          icon: Icons.history,
          child: well.pumpLogs.isEmpty
              ? Text(s.t('لا توجد جلسات ضخ مسجلة بعد.', 'No pump logs yet.'), style: const TextStyle(color: NwdColors.textSecondary))
              : Column(
                  children: well.pumpLogs.reversed.take(15).map((l) {
                    return ListTile(
                      dense: true,
                      leading: const Icon(Icons.water_drop, color: NwdColors.cyan, size: 18),
                      title: Text('${l.strokes.toStringAsFixed(0)} stk  •  ${l.volumeBbl.toStringAsFixed(1)} bbl (${l.spm.toStringAsFixed(0)} SPM)'),
                      trailing: Text('Cum: ${l.cumVolumeBbl.toStringAsFixed(1)} bbl', style: const TextStyle(color: NwdColors.emerald)),
                    );
                  }).toList(),
                ),
        ),
      ],
    );
  }
}
