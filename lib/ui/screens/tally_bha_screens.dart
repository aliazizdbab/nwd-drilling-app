import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nwd_drilling_app/core/engineering/api_catalog.dart';
import 'package:nwd_drilling_app/core/engineering/drilling_equations.dart';
import 'package:nwd_drilling_app/core/models/drilling_models.dart';
import 'package:nwd_drilling_app/core/services/export_service.dart';
import 'package:nwd_drilling_app/core/state/app_state.dart';
import 'package:nwd_drilling_app/ui/theme/nwd_theme.dart';

/// Tab 2: Pipe Tally Screen
class TallyScreen extends StatefulWidget {
  const TallyScreen({super.key});

  @override
  State<TallyScreen> createState() => _TallyScreenState();
}

class _TallyScreenState extends State<TallyScreen> {
  final _lenCtrl = TextEditingController(text: '31.20');
  final _noteCtrl = TextEditingController();
  PipeSpec _selectedPipe = ApiCatalog.drillPipes[5]; // 5" DP 19.5#

  @override
  void dispose() {
    _lenCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final well = app.activeWell;
    final s = app.s;
    final canEdit = app.canEditActiveWell;

    double runningDp = 0.0;
    final bhaLen = well.bhaLengthFt;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            MetricTile(label: s.t('عدد المواسير', 'Joints'), value: '${well.tally.length}', unit: 'Jnt'),
            MetricTile(label: s.t('إجمالي DP', 'Total DP'), value: well.tallyLengthFt.toStringAsFixed(2), unit: 'ft', accent: NwdColors.emerald),
            MetricTile(label: s.t('إجمالي BHA + DP', 'BHA + DP'), value: well.totalStringLengthFt.toStringAsFixed(2), unit: 'ft', accent: NwdColors.amber),
          ],
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: s.t('إضافة ماسورة للحصر', 'Add Pipe Joint'),
          icon: Icons.add_road,
          trailing: ElevatedButton.icon(
            onPressed: () async {
              final path = await ExportService.exportTallyToExcel(well);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('${s.t("تم تصدير Excel:", "Excel exported:")} $path')),
                );
              }
            },
            icon: const Icon(Icons.table_view, size: 18),
            label: const Text('Excel'),
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<PipeSpec>(
                  initialValue: _selectedPipe,
                  decoration: InputDecoration(labelText: s.t('نوع الأنبوب', 'Pipe Spec')),
                  items: ApiCatalog.drillPipes
                      .map((p) => DropdownMenuItem(value: p, child: Text(p.name)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedPipe = v);
                  },
                ),
              ),
              SizedBox(
                width: 120,
                child: TextField(
                  controller: _lenCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: s.t('الطول (ft)', 'Len (ft)')),
                ),
              ),
              SizedBox(
                width: 180,
                child: TextField(
                  controller: _noteCtrl,
                  decoration: InputDecoration(labelText: s.t('ملاحظات', 'Notes')),
                ),
              ),
              ElevatedButton.icon(
                onPressed: !canEdit
                    ? null
                    : () {
                        final len = double.tryParse(_lenCtrl.text) ?? 31.2;
                        final nextJnt = well.tally.length + 1;
                        final nextStd = ((nextJnt - 1) ~/ 3) + 1;
                        final list = List<TallyJoint>.from(well.tally)
                          ..add(TallyJoint(
                            id: 't_${DateTime.now().millisecondsSinceEpoch}',
                            standNo: nextStd,
                            jointNo: nextJnt,
                            pipeName: _selectedPipe.name,
                            odIn: _selectedPipe.odIn,
                            idIn: _selectedPipe.idIn,
                            weightLbFt: _selectedPipe.weightLbFt,
                            lengthFt: len,
                            notes: _noteCtrl.text.trim(),
                          ));
                        app.updateActiveWell(well.copyWith(tally: list), auditAction: 'ADD_TALLY_JOINT');
                        _noteCtrl.clear();
                      },
                icon: const Icon(Icons.add),
                label: Text(s.t('+ ماسورة', '+ Joint')),
              ),
              if (well.tally.isNotEmpty && canEdit)
                OutlinedButton.icon(
                  onPressed: () {
                    final list = List<TallyJoint>.from(well.tally)..removeLast();
                    app.updateActiveWell(well.copyWith(tally: list), auditAction: 'DEL_LAST_JOINT');
                  },
                  icon: const Icon(Icons.backspace_outlined, size: 18),
                  label: Text(s.t('حذف الأخير', 'Remove Last')),
                ),
            ],
          ),
        ),
        SectionCard(
          title: s.t('جدول حصر المواسير (Pipe Tally)', 'Pipe Tally Table'),
          icon: Icons.format_list_numbered,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 18,
              columns: [
                const DataColumn(label: Text('STD')),
                const DataColumn(label: Text('Jnt')),
                DataColumn(label: Text(s.t('الأنبوب', 'Pipe'))),
                DataColumn(label: Text(s.t('الطول (ft)', 'Len (ft)'))),
                DataColumn(label: Text(s.t('إجمالي DP', 'Cum DP'))),
                DataColumn(label: Text(s.t('BHA + DP', 'BHA + DP'))),
                DataColumn(label: Text(s.t('ملاحظات', 'Notes'))),
              ],
              rows: well.tally.map((j) {
                runningDp += j.lengthFt;
                return DataRow(cells: [
                  DataCell(Text('${j.standNo}')),
                  DataCell(Text('${j.jointNo}')),
                  DataCell(Text(j.pipeName)),
                  DataCell(Text(j.lengthFt.toStringAsFixed(2))),
                  DataCell(Text(runningDp.toStringAsFixed(2))),
                  DataCell(Text((bhaLen + runningDp).toStringAsFixed(2), style: const TextStyle(color: NwdColors.cyan, fontWeight: FontWeight.bold))),
                  DataCell(Text(j.notes)),
                ]);
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tab 3: BHA Builder Screen
class BhaScreen extends StatefulWidget {
  const BhaScreen({super.key});

  @override
  State<BhaScreen> createState() => _BhaScreenState();
}

class _BhaScreenState extends State<BhaScreen> {
  double _targetWob = 25.0;
  double _incDeg = 0.0;
  double _fpnPct = 80.0;
  PipeSpec _selectedComp = ApiCatalog.bhaComponents.first;
  final _qtyCtrl = TextEditingController(text: '1');
  final _lenCtrl = TextEditingController(text: '30.5');

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _lenCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final well = app.activeWell;
    final s = app.s;
    final canEdit = app.canEditActiveWellSpecs;

    final reqAirWt = DrillingEquations.requiredBhaAirWeightKlb(
      targetWobKlb: _targetWob,
      mudWeightPpg: well.mudWeightPpg,
      inclinationDeg: _incDeg,
      neutralPointPercent: _fpnPct,
    );
    final actualAirWt = well.bhaAirWeightKlb;
    final actualBuoyedWt = actualAirWt * well.buoyancyFactor;
    final isSafe = actualAirWt >= reqAirWt;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionCard(
          title: s.t('مستشار نقطة التعادل ووزن الـ BHA (Neutral Point)', 'BHA Neutral Point & WOB Advisor'),
          icon: Icons.balance,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  MetricTile(label: s.t('طول BHA', 'BHA Length'), value: well.bhaLengthFt.toStringAsFixed(1), unit: 'ft'),
                  MetricTile(label: s.t('الوزن بالهواء', 'Air Weight'), value: actualAirWt.toStringAsFixed(1), unit: 'klb'),
                  MetricTile(label: s.t('الوزن بعد الطفو', 'Buoyed Weight'), value: actualBuoyedWt.toStringAsFixed(1), unit: 'klb', accent: NwdColors.emerald),
                  MetricTile(
                    label: s.t('الوزن المطلوب بالهواء', 'Req Air Wt'),
                    value: reqAirWt.toStringAsFixed(1),
                    unit: 'klb',
                    accent: isSafe ? NwdColors.emerald : NwdColors.red,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${s.t("أقصى WOB مستهدف", "Target WOB")}: ${_targetWob.toStringAsFixed(0)} klb'),
                        Slider(value: _targetWob, min: 5, max: 60, onChanged: (v) => setState(() => _targetWob = v)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${s.t("زاوية الميل", "Inclination")}: ${_incDeg.toStringAsFixed(0)}°'),
                        Slider(value: _incDeg, min: 0, max: 75, onChanged: (v) => setState(() => _incDeg = v)),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${s.t("نقطة التعادل Fpn", "Neutral Point")}: ${_fpnPct.toStringAsFixed(0)}%'),
                        Slider(value: _fpnPct, min: 65, max: 90, onChanged: (v) => setState(() => _fpnPct = v)),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (canEdit)
          SectionCard(
            title: s.t('إضافة مكون من كتالوج IFP / Drillco', 'Add Component from API/IFP Catalog'),
            icon: Icons.add_box_outlined,
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(
                  width: 240,
                  child: DropdownButtonFormField<PipeSpec>(
                    initialValue: _selectedComp,
                    decoration: InputDecoration(labelText: s.t('المكون', 'Component')),
                    items: ApiCatalog.bhaComponents
                        .map((c) => DropdownMenuItem(value: c, child: Text(c.name)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedComp = v);
                    },
                  ),
                ),
                SizedBox(
                  width: 80,
                  child: TextField(controller: _qtyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Qty')),
                ),
                SizedBox(
                  width: 110,
                  child: TextField(controller: _lenCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Len (ft)')),
                ),
                ElevatedButton.icon(
                  onPressed: () {
                    final list = List<BhaComponent>.from(well.bha)
                      ..add(BhaComponent(
                        id: 'b_${DateTime.now().millisecondsSinceEpoch}',
                        name: _selectedComp.name,
                        category: _selectedComp.category,
                        qty: int.tryParse(_qtyCtrl.text) ?? 1,
                        odIn: _selectedComp.odIn,
                        idIn: _selectedComp.idIn,
                        weightLbFt: _selectedComp.weightLbFt,
                        lengthFt: double.tryParse(_lenCtrl.text) ?? 30.5,
                        connection: _selectedComp.connection,
                      ));
                    app.updateActiveWell(well.copyWith(bha: list), auditAction: 'ADD_BHA_COMP');
                  },
                  icon: const Icon(Icons.add),
                  label: Text(s.t('+ إدراج', '+ Insert')),
                ),
              ],
            ),
          ),
        SectionCard(
          title: s.t('جدول مكونات وأوزان الـ BHA', 'BHA Components & Weights'),
          icon: Icons.build_circle,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 16,
              columns: [
                const DataColumn(label: Text('Qty')),
                DataColumn(label: Text(s.t('المكون', 'Component'))),
                const DataColumn(label: Text('OD / ID (in)')),
                const DataColumn(label: Text('Len (ft)')),
                const DataColumn(label: Text('Air (klb)')),
                const DataColumn(label: Text('Buoyed (klb)')),
                if (canEdit) const DataColumn(label: Text('')),
              ],
              rows: well.bha.map((c) {
                return DataRow(cells: [
                  DataCell(Text('${c.qty}')),
                  DataCell(Text(c.name)),
                  DataCell(Text('${c.odIn} / ${c.idIn}')),
                  DataCell(Text(c.totalLengthFt.toStringAsFixed(1))),
                  DataCell(Text(c.airWeightKlb.toStringAsFixed(2))),
                  DataCell(Text(c.buoyedWeightKlb(well.mudWeightPpg).toStringAsFixed(2), style: const TextStyle(color: NwdColors.cyan))),
                  if (canEdit)
                    DataCell(IconButton(
                      icon: const Icon(Icons.delete_outline, color: NwdColors.red, size: 18),
                      onPressed: () {
                        final list = well.bha.where((x) => x.id != c.id).toList();
                        app.updateActiveWell(well.copyWith(bha: list), auditAction: 'DEL_BHA_COMP');
                      },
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
