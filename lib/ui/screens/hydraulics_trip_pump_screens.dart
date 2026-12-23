import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import 'package:nwd_drilling_app/core/engineering/drilling_equations.dart';
import 'package:nwd_drilling_app/core/models/drilling_models.dart';
import 'package:nwd_drilling_app/core/services/export_service.dart';
import 'package:nwd_drilling_app/core/state/app_state.dart';
import 'package:nwd_drilling_app/core/units/unit_converter.dart';
import 'package:nwd_drilling_app/ui/theme/nwd_theme.dart';

/// Tab 4: Capacities, Pump & Hydraulics Screen (Bit Nozzle Editor, Smart Flow Advisor, SPP Breakdown & ECD Curve)
class HydraulicsScreen extends StatefulWidget {
  const HydraulicsScreen({super.key});

  @override
  State<HydraulicsScreen> createState() => _HydraulicsScreenState();
}

class _HydraulicsScreenState extends State<HydraulicsScreen> {
  int _chartTab = 0; // 0 = SPP Breakdown, 1 = ECD vs Depth

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final well = app.activeWell;
    final u = app.unitSystem;
    final s = app.s;
    final canEdit = app.canEditActiveWellSpecs;

    final spp = well.sppBreakdown;
    final adv = well.flowAdvisor;
    final hhp = DrillingEquations.bitHydraulicHorsepower(bitPressureDropPsi: well.bitPressureDropPsi, flowRateGpm: well.flowRateGpm);
    final hsi = DrillingEquations.hsi(bitHhp: hhp, bitSizeIn: well.holeSizeIn);
    final impact = DrillingEquations.jetImpactForceLbf(flowRateGpm: well.flowRateGpm, mudWeightPpg: well.mudWeightPpg, bitPressureDropPsi: well.bitPressureDropPsi);
    final jetVel = DrillingEquations.nozzleVelocityFtPerSec(flowRateGpm: well.flowRateGpm, tfaSqIn: well.tfaSqIn);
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
            MetricTile(label: s.t('ضغط SPP الكلي', 'Total Est SPP'), value: UnitConverter.pressure(spp.totalSppPsi, u).toStringAsFixed(0), unit: UnitConverter.pressureUnit(u), accent: NwdColors.cyan),
            MetricTile(label: s.t('فقدان الدقاق / TFA', 'Bit ΔP / TFA'), value: '${well.bitPressureDropPsi.toStringAsFixed(0)} / ${well.tfaSqIn.toStringAsFixed(3)}', unit: 'psi'),
            MetricTile(label: 'HHP / HSI / Jet', value: '${hhp.toStringAsFixed(0)} / ${hsi.toStringAsFixed(2)} / ${jetVel.toStringAsFixed(0)}', unit: 'ft/s', accent: NwdColors.emerald),
            MetricTile(label: s.t('إجمالي RPM / الصدم', 'Total RPM / Impact'), value: '${well.totalBitRpm.toStringAsFixed(0)} / ${impact.toStringAsFixed(0)}', unit: 'lbf'),
          ],
        ),
        const SizedBox(height: 14),

        // Smart Flow Rate Advisor
        SectionCard(
          title: s.t('مستشار التدفق الذكي والسرعة الحلقية (Smart Flow Rate Advisor)', 'Smart Flow Rate & AV Advisor'),
          icon: Icons.auto_awesome,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  Chip(label: Text('AV (DP): ${adv.avDpFtMin.toStringAsFixed(0)} ft/min')),
                  Chip(label: Text('AV (BHA): ${adv.avBhaFtMin.toStringAsFixed(0)} ft/min')),
                  Chip(label: Text('AV (Csg): ${adv.avCsgFtMin.toStringAsFixed(0)} ft/min')),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: !app.canEditActiveWell
                        ? null
                        : () => app.updateActiveWell(well.copyWith(spm: adv.spmMin.roundToDouble()), auditAction: 'APPLY_MIN_SPM'),
                    child: Text('${s.t("ضبط الأدنى", "Min")}: ${adv.qMinGpm.toStringAsFixed(0)} GPM (${adv.spmMin.toStringAsFixed(0)} SPM)'),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: NwdColors.emerald, foregroundColor: Colors.white),
                    onPressed: !app.canEditActiveWell
                        ? null
                        : () => app.updateActiveWell(well.copyWith(spm: adv.spmOptimal.roundToDouble()), auditAction: 'APPLY_OPT_SPM'),
                    icon: const Icon(Icons.bolt, size: 18),
                    label: Text('${s.t("تطبيق الأمثل", "Apply Optimal")}: ${adv.qOptimalGpm.toStringAsFixed(0)} GPM (${adv.spmOptimal.toStringAsFixed(0)} SPM)'),
                  ),
                  OutlinedButton(
                    onPressed: !app.canEditActiveWell
                        ? null
                        : () => app.updateActiveWell(well.copyWith(spm: adv.spmMax.roundToDouble()), auditAction: 'APPLY_MAX_SPM'),
                    child: Text('${s.t("ضبط الأقصى", "Max")}: ${adv.qMaxGpm.toStringAsFixed(0)} GPM (${adv.spmMax.toStringAsFixed(0)} SPM)'),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Interactive SPP Breakdown & ECD vs Depth Charts
        SectionCard(
          title: s.t('الرسوم البيانية الهيدروليكية (توزيع SPP ومنحنى ECD)', 'Hydraulics Charts (SPP Breakdown & ECD Curve)'),
          icon: Icons.bar_chart,
          trailing: SegmentedButton<int>(
            segments: [
              ButtonSegment(value: 0, label: Text(s.t('توزيع SPP', 'SPP'))),
              ButtonSegment(value: 1, label: Text(s.t('منحنى ECD', 'ECD'))),
            ],
            selected: {_chartTab},
            onSelectionChanged: (v) => setState(() => _chartTab = v.first),
          ),
          child: SizedBox(
            height: 220,
            width: double.infinity,
            child: _chartTab == 0
                ? CustomPaint(painter: _SppBreakdownPainter(spp))
                : CustomPaint(painter: _EcdDepthCurvePainter(well)),
          ),
        ),

        // Dynamic Bit Nozzles Editor + Washout + Pump & Mud Steppers
        SectionCard(
          title: s.t('فوهات الدقاق (1/32 in) والـ Washout وإعدادات المضخة', 'Bit Nozzles, Washout & Pump Settings'),
          icon: Icons.tune,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Bit Nozzles row
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('${s.t("فوهات الدقاق", "Nozzles")}:', style: const TextStyle(fontWeight: FontWeight.bold)),
                  ...List.generate(well.bitNozzles32.length, (i) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(color: NwdColors.bg, borderRadius: BorderRadius.circular(8), border: Border.all(color: NwdColors.border)),
                      child: DropdownButton<double>(
                        underline: const SizedBox.shrink(),
                        value: well.bitNozzles32[i],
                        items: [8, 9, 10, 11, 12, 13, 14, 15, 16, 18, 20, 22, 24]
                            .map((n) => DropdownMenuItem(value: n.toDouble(), child: Text('$n/32"')))
                            .toList(),
                        onChanged: !canEdit
                            ? null
                            : (v) {
                                if (v == null) return;
                                final list = List<double>.from(well.bitNozzles32);
                                list[i] = v;
                                app.updateActiveWell(well.copyWith(bitNozzles32: list), auditAction: 'EDIT_NOZZLE');
                              },
                      ),
                    );
                  }),
                  if (canEdit && well.bitNozzles32.length < 8)
                    IconButton(
                      tooltip: s.t('+ زيادة فوهة', '+ Add Nozzle'),
                      onPressed: () {
                        final list = List<double>.from(well.bitNozzles32)..add(13.0);
                        app.updateActiveWell(well.copyWith(bitNozzles32: list), auditAction: 'ADD_NOZZLE');
                      },
                      icon: const Icon(Icons.add_circle, color: NwdColors.emerald),
                    ),
                  if (canEdit && well.bitNozzles32.length > 1)
                    IconButton(
                      tooltip: s.t('− تقليص فوهة', '- Remove Nozzle'),
                      onPressed: () {
                        final list = List<double>.from(well.bitNozzles32)..removeLast();
                        app.updateActiveWell(well.copyWith(bitNozzles32: list), auditAction: 'REMOVE_NOZZLE');
                      },
                      icon: const Icon(Icons.remove_circle, color: NwdColors.red),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              // Washout Mode & Presets
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(value: 'vol', label: Text(s.t('تضخم حجم %', 'Vol %'))),
                      ButtonSegment(value: 'dia', label: Text(s.t('تضخم قطر %', 'Dia %'))),
                    ],
                    selected: {well.washoutMode},
                    onSelectionChanged: !canEdit
                        ? null
                        : (v) => app.updateActiveWell(well.copyWith(washoutMode: v.first), auditAction: 'SET_WASHOUT_MODE'),
                  ),
                  ...[0.0, 5.0, 10.0, 15.0, 20.0].map((w) => ChoiceChip(
                        label: Text('+${w.toInt()}%'),
                        selected: well.washoutPct == w,
                        onSelected: !canEdit
                            ? null
                            : (_) => app.updateActiveWell(well.copyWith(washoutPct: w), auditAction: 'SET_WASHOUT'),
                      )),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _paramStepper(label: 'SPM', value: well.spm, step: 5, enabled: app.canEditActiveWell, onChanged: (v) => app.updateActiveWell(well.copyWith(spm: v.clamp(0, 160)), auditAction: 'SET_SPM')),
                  _paramStepper(label: 'MW (ppg)', value: well.mudWeightPpg, step: 0.2, enabled: canEdit, onChanged: (v) => app.updateActiveWell(well.copyWith(mudWeightPpg: v.clamp(8.3, 22.0)), auditAction: 'SET_MW')),
                  _paramStepper(label: 'Liner (in)', value: well.linerIn, step: 0.5, enabled: canEdit, onChanged: (v) => app.updateActiveWell(well.copyWith(linerIn: v.clamp(4.0, 8.0)), auditAction: 'SET_LINER')),
                  _paramStepper(label: 'Motor ΔP', value: well.motorPressureDropPsi, step: 25, enabled: canEdit, onChanged: (v) => app.updateActiveWell(well.copyWith(motorPressureDropPsi: v.clamp(0, 1200)), auditAction: 'SET_MOTOR_DP')),
                  _paramStepper(label: 'Surf RPM', value: well.surfaceRpm, step: 10, enabled: app.canEditActiveWell, onChanged: (v) => app.updateActiveWell(well.copyWith(surfaceRpm: v.clamp(0, 200)), auditAction: 'SET_SURF_RPM')),
                  _paramStepper(label: 'PV (cP)', value: well.pvCp, step: 2, enabled: canEdit, onChanged: (v) => app.updateActiveWell(well.copyWith(pvCp: v.clamp(1, 80)), auditAction: 'SET_PV')),
                  _paramStepper(label: 'YP', value: well.ypLbf100, step: 2, enabled: canEdit, onChanged: (v) => app.updateActiveWell(well.copyWith(ypLbf100: v.clamp(1, 60)), auditAction: 'SET_YP')),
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
      decoration: BoxDecoration(color: NwdColors.bg, borderRadius: BorderRadius.circular(10), border: Border.all(color: NwdColors.border)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: const TextStyle(color: NwdColors.textSecondary)),
          IconButton(visualDensity: VisualDensity.compact, onPressed: enabled ? () => onChanged(value - step) : null, icon: const Icon(Icons.remove_circle_outline, size: 18)),
          Text(value.toStringAsFixed(step < 1 ? 1 : 0), style: const TextStyle(fontWeight: FontWeight.bold, color: NwdColors.cyan)),
          IconButton(visualDensity: VisualDensity.compact, onPressed: enabled ? () => onChanged(value + step) : null, icon: const Icon(Icons.add_circle_outline, size: 18)),
        ],
      ),
    );
  }
}

class _SppBreakdownPainter extends CustomPainter {
  final SppBreakdownResult spp;
  _SppBreakdownPainter(this.spp);

  @override
  void paint(Canvas canvas, Size size) {
    final items = [
      ('Surface', spp.surfaceLossPsi, const Color(0xFF38BDF8)),
      ('String', spp.stringLossPsi, NwdColors.cyan),
      ('Motor', spp.motorLossPsi, const Color(0xFFA855F7)),
      ('Bit ΔP', spp.bitLossPsi, NwdColors.emerald),
      ('Annulus', spp.annularLossPsi, NwdColors.amber),
    ];
    final maxVal = items.map((e) => e.$2).fold(100.0, (a, b) => a > b ? a : b);
    final rowH = size.height / items.length;
    const labelW = 72.0;
    final barMaxW = (size.width - labelW - 76).clamp(40.0, double.infinity);

    for (int i = 0; i < items.length; i++) {
      final (label, val, color) = items[i];
      final y = i * rowH + 8;
      final pct = spp.totalSppPsi > 0 ? (val / spp.totalSppPsi) * 100 : 0.0;
      final barW = (val / maxVal) * barMaxW;

      final tp = TextPainter(
        text: TextSpan(text: label, style: const TextStyle(color: NwdColors.textSecondary, fontSize: 12)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y + 4));

      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(labelW, y + 3, barMaxW, rowH - 18), const Radius.circular(6)),
        Paint()..color = NwdColors.bg,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(labelW, y + 3, barW, rowH - 18), const Radius.circular(6)),
        Paint()..color = color,
      );

      final vp = TextPainter(
        text: TextSpan(
          text: '${val.toStringAsFixed(0)} psi (${pct.toStringAsFixed(0)}%)',
          style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.bold),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      vp.paint(canvas, Offset(labelW + barMaxW + 8, y + 4));
    }
  }

  @override
  bool shouldRepaint(covariant _SppBreakdownPainter old) => true;
}

class _EcdDepthCurvePainter extends CustomPainter {
  final WellModel well;
  _EcdDepthCurvePainter(this.well);

  @override
  void paint(Canvas canvas, Size size) {
    final padL = 56.0;
    final padR = 20.0;
    final padT = 18.0;
    final padB = 26.0;
    final plotW = size.width - padL - padR;
    final plotH = size.height - padT - padB;
    final maxD = well.currentBitDepthFt > 100 ? well.currentBitDepthFt : 8000.0;
    final minMw = (well.mudWeightPpg - 0.5).clamp(7.0, 25.0);
    final maxMw = (well.ecdPpg + 1.0).clamp(minMw + 1.5, 25.0);

    final axisPaint = Paint()..color = NwdColors.border..strokeWidth = 1;
    canvas.drawLine(Offset(padL, padT), Offset(padL, padT + plotH), axisPaint);
    canvas.drawLine(Offset(padL, padT + plotH), Offset(padL + plotW, padT + plotH), axisPaint);

    double xFor(double mw) => padL + ((mw - minMw) / (maxMw - minMw)) * plotW;
    double yFor(double d) => padT + (d / maxD) * plotH;

    // Static MW vertical line
    final mwX = xFor(well.mudWeightPpg);
    canvas.drawLine(Offset(mwX, padT), Offset(mwX, padT + plotH), Paint()..color = NwdColors.cyan..strokeWidth = 2);

    // ECD curve from surface to bit depth
    final path = Path()..moveTo(mwX, padT);
    for (int i = 1; i <= 10; i++) {
      final d = maxD * (i / 10.0);
      final pAnn = DrillingEquations.binghamAnnularPressureLossPsi(
        pvCp: well.pvCp,
        ypLbf100SqFt: well.ypLbf100,
        avFtMin: well.annularVelocityFtMin,
        holeIdIn: well.holeSizeIn,
        pipeOdIn: well.dpOdIn,
        lengthFt: d,
      );
      final tvdFrac = well.currentBitDepthFt > 0 ? (well.tvdFt / well.currentBitDepthFt) : 1.0;
      final ecd = DrillingEquations.ecdPpg(mudWeightPpg: well.mudWeightPpg, annularPressureLossPsi: pAnn, tvdFt: d * tvdFrac);
      path.lineTo(xFor(ecd.clamp(minMw, maxMw)), yFor(d));
    }
    canvas.drawPath(path, Paint()..color = NwdColors.amber..style = PaintingStyle.stroke..strokeWidth = 3);

    void drawTxt(String t, Offset o, Color c) {
      final tp = TextPainter(text: TextSpan(text: t, style: TextStyle(color: c, fontSize: 11)), textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, o);
    }

    drawTxt('0 ft', const Offset(4, 14), NwdColors.textSecondary);
    drawTxt('${maxD.toStringAsFixed(0)} ft', Offset(2, padT + plotH - 12), NwdColors.textSecondary);
    drawTxt('MW: ${well.mudWeightPpg.toStringAsFixed(2)}', Offset(mwX - 18, padT + plotH + 6), NwdColors.cyan);
    drawTxt('ECD: ${well.ecdPpg.toStringAsFixed(2)} ppg', Offset(xFor(well.ecdPpg) - 45, padT + 2), NwdColors.amber);
  }

  @override
  bool shouldRepaint(covariant _EcdDepthCurvePainter old) => true;
}

/// Tab 5: Trip Sheet (Trip Tank Monitor + Trip Reason Log)
class TripSheetScreen extends StatefulWidget {
  const TripSheetScreen({super.key});

  @override
  State<TripSheetScreen> createState() => _TripSheetScreenState();
}

class _TripSheetScreenState extends State<TripSheetScreen> {
  String _direction = 'POOH';
  bool _closedEnd = false;
  final _measuredCtrl = TextEditingController(text: '0.65');
  final _reasonCtrl = TextEditingController();

  @override
  void dispose() {
    _measuredCtrl.dispose();
    _reasonCtrl.dispose();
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
                width: 130,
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
          title: s.t('سجل مقارنة Trip Tank (حد التنبيه: ${well.alertLimits.tripToleranceBbl} bbl)', 'Trip Tank Log'),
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
                    style: TextStyle(color: alarm ? NwdColors.red : NwdColors.emerald, fontWeight: FontWeight.bold),
                  )),
                ]);
              }).toList(),
            ),
          ),
        ),
        SectionCard(
          title: s.t('سجل أسباب الرحلات (Trip Reason Log)', 'Trip Reason Log'),
          icon: Icons.playlist_add,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _reasonCtrl,
                      decoration: InputDecoration(labelText: s.t('سبب الرحلة (تغيير دقاق، فحص BHA، جَس...)', 'Trip Reason (Bit change, BHA check...)')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: !app.canEditActiveWell
                        ? null
                        : () {
                            if (_reasonCtrl.text.trim().isEmpty) return;
                            final list = List<TripReasonRecord>.from(well.tripLog)
                              ..insert(0, TripReasonRecord(timestamp: DateTime.now(), depthFt: well.currentBitDepthFt, reason: _reasonCtrl.text.trim()));
                            app.updateActiveWell(well.copyWith(tripLog: list), auditAction: 'ADD_TRIP_REASON');
                            _reasonCtrl.clear();
                          },
                    icon: const Icon(Icons.add),
                    label: Text(s.t('+ رحلة', '+ Trip')),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...well.tripLog.map((t) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.history, size: 18, color: NwdColors.amber),
                    title: Text(t.reason),
                    subtitle: Text('${DateFormat("MM-dd HH:mm").format(t.timestamp)} • Depth: ${t.depthFt.toStringAsFixed(0)} ft'),
                  )),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tab 6: Pump Timer & Live Stroke Counter (Rig Counter Correction + PDF Log)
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
  final _corrCtrl = TextEditingController();

  @override
  void dispose() {
    _timer?.cancel();
    _corrCtrl.dispose();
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
            crossAxisAlignment: CrossAxisAlignment.start,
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
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: _running ? NwdColors.red : NwdColors.emerald, foregroundColor: Colors.white),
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
                  SizedBox(
                    width: 140,
                    child: TextField(
                      controller: _corrCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(labelText: s.t('قراءة عداد الحفارة', 'Rig Counter'), isDense: true),
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () {
                      final v = double.tryParse(_corrCtrl.text);
                      if (v != null && v >= 0) setState(() => _strokes = v);
                    },
                    child: Text(s.t('تصحيح', 'Sync')),
                  ),
                ],
              ),
            ],
          ),
        ),
        SectionCard(
          title: s.t('سجل جلسات الضخ (${well.pumpLogs.length})', 'Pump Session Log'),
          icon: Icons.history,
          trailing: Wrap(
            spacing: 8,
            children: [
              ElevatedButton.icon(
                onPressed: () => ExportService.printPumpLogPdf(app.activeRig, well),
                icon: const Icon(Icons.picture_as_pdf, size: 18),
                label: const Text('PDF'),
              ),
              if (well.pumpLogs.isNotEmpty && app.canEditActiveWell)
                OutlinedButton(
                  onPressed: () => app.updateActiveWell(well.copyWith(pumpLogs: []), auditAction: 'CLEAR_PUMP_LOG'),
                  child: Text(s.t('مسح', 'Clear')),
                ),
            ],
          ),
          child: well.pumpLogs.isEmpty
              ? Text(s.t('لا توجد جلسات ضخ مسجلة بعد.', 'No pump logs yet.'), style: const TextStyle(color: NwdColors.textSecondary))
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('Start')),
                      DataColumn(label: Text('End')),
                      DataColumn(label: Text('Dur')),
                      DataColumn(label: Text('SPM')),
                      DataColumn(label: Text('Strokes')),
                      DataColumn(label: Text('bbl')),
                      DataColumn(label: Text('Cum bbl')),
                    ],
                    rows: well.pumpLogs.reversed.take(20).map((l) {
                      final tf = DateFormat('HH:mm:ss');
                      return DataRow(cells: [
                        DataCell(Text(tf.format(l.startTime))),
                        DataCell(Text(tf.format(l.endTime))),
                        DataCell(Text('${(l.duration.inSeconds / 60.0).toStringAsFixed(1)}m')),
                        DataCell(Text(l.spm.toStringAsFixed(0))),
                        DataCell(Text(l.strokes.toStringAsFixed(0))),
                        DataCell(Text(l.volumeBbl.toStringAsFixed(1))),
                        DataCell(Text(l.cumVolumeBbl.toStringAsFixed(1), style: const TextStyle(color: NwdColors.emerald))),
                      ]);
                    }).toList(),
                  ),
                ),
        ),
      ],
    );
  }
}
