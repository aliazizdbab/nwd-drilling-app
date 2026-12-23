import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nwd_drilling_app/core/engineering/api_catalog.dart';
import 'package:nwd_drilling_app/core/engineering/drilling_equations.dart';
import 'package:nwd_drilling_app/core/models/drilling_models.dart';
import 'package:nwd_drilling_app/core/services/export_service.dart';
import 'package:nwd_drilling_app/core/state/app_state.dart';
import 'package:nwd_drilling_app/ui/theme/nwd_theme.dart';

/// Tab 2: Pipe Tally Screen (Reorder, Jump-to-Stand, Multi-Select Delete, CSV Import, Excel Export)
class TallyScreen extends StatefulWidget {
  const TallyScreen({super.key});

  @override
  State<TallyScreen> createState() => _TallyScreenState();
}

class _TallyScreenState extends State<TallyScreen> {
  final _lenCtrl = TextEditingController(text: '31.20');
  final _noteCtrl = TextEditingController();
  final _jumpCtrl = TextEditingController();
  final Set<String> _selectedIds = {};
  int? _highlightStand;
  PipeSpec _selectedPipe = ApiCatalog.drillPipes[12]; // 5" DP 19.5#

  @override
  void dispose() {
    _lenCtrl.dispose();
    _noteCtrl.dispose();
    _jumpCtrl.dispose();
    super.dispose();
  }

  List<TallyJoint> _renumber(List<TallyJoint> list) {
    return List.generate(list.length, (i) => list[i].copyWith(jointNo: i + 1, standNo: (i ~/ 3) + 1));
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
          title: s.t('إدارة وإضافة حصر المواسير', 'Manage & Add Pipe Tally'),
          icon: Icons.add_road,
          trailing: Wrap(
            spacing: 8,
            children: [
              if (canEdit)
                OutlinedButton.icon(
                  onPressed: () => _showImportTallyDialog(context, app),
                  icon: const Icon(Icons.upload_file, size: 18),
                  label: Text(s.t('استيراد CSV', 'Import CSV')),
                ),
              ElevatedButton.icon(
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
            ],
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 230,
                child: DropdownButtonFormField<PipeSpec>(
                  initialValue: _selectedPipe,
                  decoration: InputDecoration(labelText: s.t('نوع الأنبوب', 'Pipe Spec')),
                  items: ApiCatalog.drillPipes.map((p) => DropdownMenuItem(value: p, child: Text(p.name))).toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _selectedPipe = v);
                  },
                ),
              ),
              SizedBox(
                width: 110,
                child: TextField(
                  controller: _lenCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: s.t('الطول (ft)', 'Len (ft)')),
                ),
              ),
              SizedBox(
                width: 150,
                child: TextField(controller: _noteCtrl, decoration: InputDecoration(labelText: s.t('ملاحظات', 'Notes'))),
              ),
              ElevatedButton.icon(
                onPressed: !canEdit
                    ? null
                    : () {
                        final len = double.tryParse(_lenCtrl.text) ?? 31.2;
                        final list = List<TallyJoint>.from(well.tally)
                          ..add(TallyJoint(
                            id: 't_${DateTime.now().millisecondsSinceEpoch}',
                            standNo: (well.tally.length ~/ 3) + 1,
                            jointNo: well.tally.length + 1,
                            pipeName: _selectedPipe.name,
                            odIn: _selectedPipe.odIn,
                            idIn: _selectedPipe.idIn,
                            weightLbFt: _selectedPipe.weightLbFt,
                            lengthFt: len,
                            notes: _noteCtrl.text.trim(),
                          ));
                        app.updateActiveWell(well.copyWith(tally: _renumber(list)), auditAction: 'ADD_TALLY_JOINT');
                        _noteCtrl.clear();
                      },
                icon: const Icon(Icons.add),
                label: Text(s.t('+ ماسورة', '+ Joint')),
              ),
              SizedBox(
                width: 95,
                child: TextField(
                  controller: _jumpCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: s.t('ستاند #', 'STD #'), isDense: true),
                  onSubmitted: (v) => setState(() => _highlightStand = int.tryParse(v)),
                ),
              ),
              if (_selectedIds.isNotEmpty && canEdit)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: NwdColors.red, foregroundColor: Colors.white),
                  onPressed: () {
                    final list = well.tally.where((j) => !_selectedIds.contains(j.id)).toList();
                    _selectedIds.clear();
                    app.updateActiveWell(well.copyWith(tally: _renumber(list)), auditAction: 'DELETE_SELECTED_TALLY');
                  },
                  icon: const Icon(Icons.delete, size: 18),
                  label: Text('${s.t("حذف المختار", "Delete")} (${_selectedIds.length})'),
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
              columnSpacing: 14,
              columns: [
                if (canEdit) const DataColumn(label: Text('✓')),
                if (canEdit) DataColumn(label: Text(s.t('ترتيب', 'Move'))),
                const DataColumn(label: Text('STD')),
                const DataColumn(label: Text('Jnt')),
                DataColumn(label: Text(s.t('الأنبوب', 'Pipe'))),
                DataColumn(label: Text(s.t('الطول (ft)', 'Len (ft)'))),
                DataColumn(label: Text(s.t('إجمالي DP', 'Cum DP'))),
                DataColumn(label: Text(s.t('BHA + DP', 'BHA + DP'))),
                DataColumn(label: Text(s.t('ملاحظات', 'Notes'))),
              ],
              rows: List.generate(well.tally.length, (i) {
                final j = well.tally[i];
                runningDp += j.lengthFt;
                final isHighlighted = _highlightStand != null && j.standNo == _highlightStand;
                return DataRow(
                  color: isHighlighted ? WidgetStatePropertyAll(NwdColors.cyan.withValues(alpha: 0.16)) : null,
                  cells: [
                    if (canEdit)
                      DataCell(Checkbox(
                        value: _selectedIds.contains(j.id),
                        onChanged: (v) => setState(() {
                          if (v == true) {
                            _selectedIds.add(j.id);
                          } else {
                            _selectedIds.remove(j.id);
                          }
                        }),
                      )),
                    if (canEdit)
                      DataCell(Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.arrow_upward, size: 16),
                            onPressed: i == 0
                                ? null
                                : () {
                                    final list = List<TallyJoint>.from(well.tally);
                                    final item = list.removeAt(i);
                                    list.insert(i - 1, item);
                                    app.updateActiveWell(well.copyWith(tally: _renumber(list)), auditAction: 'REORDER_TALLY');
                                  },
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.arrow_downward, size: 16),
                            onPressed: i == well.tally.length - 1
                                ? null
                                : () {
                                    final list = List<TallyJoint>.from(well.tally);
                                    final item = list.removeAt(i);
                                    list.insert(i + 1, item);
                                    app.updateActiveWell(well.copyWith(tally: _renumber(list)), auditAction: 'REORDER_TALLY');
                                  },
                          ),
                        ],
                      )),
                    DataCell(Text('${j.standNo}')),
                    DataCell(Text('${j.jointNo}')),
                    DataCell(Text(j.pipeName)),
                    DataCell(Text(j.lengthFt.toStringAsFixed(2))),
                    DataCell(Text(runningDp.toStringAsFixed(2))),
                    DataCell(Text((bhaLen + runningDp).toStringAsFixed(2), style: const TextStyle(color: NwdColors.cyan, fontWeight: FontWeight.bold))),
                    DataCell(Text(j.notes)),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  void _showImportTallyDialog(BuildContext context, AppState app) {
    final pasteCtrl = TextEditingController();
    bool replaceAll = false;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(app.s.t('استيراد حصر المواسير (لصق من Excel / CSV)', 'Import Pipe Tally (Paste Excel / CSV)')),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  app.s.t('ألصق أطوال المواسير (كل سطر طول بالمتر/القدم، ويمكن إضافة ملاحظة بعد فاصلة):',
                      'Paste joint lengths (one per line, optional comma + note):'),
                  style: const TextStyle(fontSize: 12, color: NwdColors.textSecondary),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: pasteCtrl,
                  maxLines: 6,
                  decoration: const InputDecoration(hintText: '31.25\n31.18, Hardband\n31.30'),
                ),
                CheckboxListTile(
                  value: replaceAll,
                  onChanged: (v) => setDlg(() => replaceAll = v == true),
                  title: Text(app.s.t('استبدال الجدول الحالي بالكامل', 'Replace existing tally')),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(app.s.t('إلغاء', 'Cancel'))),
            ElevatedButton(
              onPressed: () {
                final existing = replaceAll ? <TallyJoint>[] : List<TallyJoint>.from(app.activeWell.tally);
                final imported = ExportService.parseTallyCsv(
                  pasteCtrl.text,
                  startJointNo: existing.length + 1,
                  pipeName: _selectedPipe.name,
                  odIn: _selectedPipe.odIn,
                  idIn: _selectedPipe.idIn,
                  weightLbFt: _selectedPipe.weightLbFt,
                );
                if (imported.isNotEmpty) {
                  app.updateActiveWell(
                    app.activeWell.copyWith(tally: _renumber([...existing, ...imported])),
                    auditAction: 'IMPORT_TALLY_CSV',
                  );
                }
                Navigator.pop(ctx);
              },
              child: Text(app.s.t('استيراد', 'Import')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tab 3: BHA Builder Screen (Custom Tool Library, Merge Duplicates, Reorder, IFP Drill Stem Design)
class BhaScreen extends StatefulWidget {
  const BhaScreen({super.key});

  @override
  State<BhaScreen> createState() => _BhaScreenState();
}

class _BhaScreenState extends State<BhaScreen> {
  double _targetWob = 25.0;
  double _incDeg = 15.0;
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

  void _mergeDuplicates(AppState app) {
    final merged = <BhaComponent>[];
    for (final c in app.activeWell.bha) {
      if (merged.isNotEmpty && merged.last.name == c.name && merged.last.odIn == c.odIn && merged.last.lengthFt == c.lengthFt) {
        merged[merged.length - 1] = merged.last.copyWith(qty: merged.last.qty + c.qty);
      } else {
        merged.add(c);
      }
    }
    app.updateActiveWell(app.activeWell.copyWith(bha: merged), auditAction: 'MERGE_BHA_DUPLICATES');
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

    // IFP B55 & B58 Drill Stem Design checks
    final dpArea = DrillingEquations.pipeCrossSectionAreaSqIn(well.dpOdIn, well.dpIdIn);
    final yieldKlb = dpArea * DrillingEquations.pipeGradeYieldKsi(well.dpGrade);
    final maxTorque = DrillingEquations.maxAllowableTorqueFtLb(
      actualTensionKlb: well.buoyedStringWeightKlb,
      yieldTensionKlb: yieldKlb,
      pureMakeUpTorqueFtLb: 28500,
    );
    final critBucklingKlb = DrillingEquations.criticalBucklingForceKlb(
      pipeOdIn: well.dpOdIn,
      pipeIdIn: well.dpIdIn,
      holeIdIn: well.holeSizeIn,
      buoyedWeightLbFt: well.dpWeightLbFt * well.buoyancyFactor,
      inclinationDeg: _incDeg,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionCard(
          title: s.t('تصميم الـ BHA ونقطة التعادل وحدود الانبعاج والعزم (IFP B52–B60)', 'BHA Neutral Point & IFP Drill Stem Design'),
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
                  MetricTile(label: s.t('الوزن المطلوب', 'Req Air Wt'), value: reqAirWt.toStringAsFixed(1), unit: 'klb', accent: isSafe ? NwdColors.emerald : NwdColors.red),
                  MetricTile(label: s.t('أقصى عزم مسموح', 'Max Torque'), value: maxTorque.toStringAsFixed(0), unit: 'ft-lb', accent: NwdColors.amber),
                  MetricTile(label: s.t('قوة الانبعاج الحرجة', 'Crit. Buckling'), value: critBucklingKlb.toStringAsFixed(1), unit: 'klb'),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${s.t("WOB مستهدف", "Target WOB")}: ${_targetWob.toStringAsFixed(0)} klb'),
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
                        Text('Fpn: ${_fpnPct.toStringAsFixed(0)}%'),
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
            title: s.t('إدراج من كتالوج IFP أو المكتبة المخصصة', 'Insert from IFP Catalog or Custom Library'),
            icon: Icons.add_box_outlined,
            trailing: Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => _mergeDuplicates(app),
                  icon: const Icon(Icons.merge_type, size: 18),
                  label: Text(s.t('جمع المتشابه', 'Merge')),
                ),
                ElevatedButton.icon(
                  onPressed: () => _showCustomBhaDialog(context, app),
                  icon: const Icon(Icons.star_border, size: 18),
                  label: Text(s.t('حفظ مكون مخصص', 'Custom Tool')),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 240,
                      child: DropdownButtonFormField<PipeSpec>(
                        initialValue: _selectedComp,
                        decoration: InputDecoration(labelText: s.t('المكون القياسي', 'Catalog Component')),
                        items: ApiCatalog.bhaComponents.map((c) => DropdownMenuItem(value: c, child: Text(c.name))).toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _selectedComp = v);
                        },
                      ),
                    ),
                    SizedBox(width: 80, child: TextField(controller: _qtyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Qty'))),
                    SizedBox(width: 110, child: TextField(controller: _lenCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Len (ft)'))),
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
                if (app.customBhaLibrary.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(s.t('المكونات المخصصة المحفوظة (اضغط للإدراج):', 'Saved Custom BHA Tools (tap to insert):'),
                      style: const TextStyle(color: NwdColors.amber, fontSize: 12)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: app.customBhaLibrary.map((tool) {
                      return ActionChip(
                        avatar: const Icon(Icons.add_circle, size: 16, color: NwdColors.emerald),
                        label: Text('${tool.name} (${tool.odIn}" / ${tool.lengthFt} ft)'),
                        onPressed: () {
                          final list = List<BhaComponent>.from(well.bha)
                            ..add(BhaComponent(
                              id: 'bc_${DateTime.now().millisecondsSinceEpoch}',
                              name: tool.name,
                              category: tool.category,
                              qty: tool.qty,
                              odIn: tool.odIn,
                              idIn: tool.idIn,
                              weightLbFt: tool.weightLbFt,
                              lengthFt: tool.lengthFt,
                              connection: tool.connection,
                              pressureDropPsi: tool.pressureDropPsi,
                            ));
                          app.updateActiveWell(well.copyWith(bha: list), auditAction: 'INSERT_SAVED_CUSTOM_BHA');
                        },
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        SectionCard(
          title: s.t('جدول مكونات وأوزان الـ BHA', 'BHA Components & Weights'),
          icon: Icons.build_circle,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 14,
              columns: [
                if (canEdit) DataColumn(label: Text(s.t('ترتيب', 'Move'))),
                const DataColumn(label: Text('Qty')),
                DataColumn(label: Text(s.t('المكون', 'Component'))),
                const DataColumn(label: Text('OD / ID (in)')),
                const DataColumn(label: Text('Len (ft)')),
                const DataColumn(label: Text('Air (klb)')),
                const DataColumn(label: Text('Buoyed (klb)')),
                if (canEdit) const DataColumn(label: Text('')),
              ],
              rows: List.generate(well.bha.length, (i) {
                final c = well.bha[i];
                return DataRow(cells: [
                  if (canEdit)
                    DataCell(Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.arrow_upward, size: 16),
                          onPressed: i == 0
                              ? null
                              : () {
                                  final list = List<BhaComponent>.from(well.bha);
                                  final item = list.removeAt(i);
                                  list.insert(i - 1, item);
                                  app.updateActiveWell(well.copyWith(bha: list), auditAction: 'REORDER_BHA');
                                },
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.arrow_downward, size: 16),
                          onPressed: i == well.bha.length - 1
                              ? null
                              : () {
                                  final list = List<BhaComponent>.from(well.bha);
                                  final item = list.removeAt(i);
                                  list.insert(i + 1, item);
                                  app.updateActiveWell(well.copyWith(bha: list), auditAction: 'REORDER_BHA');
                                },
                        ),
                      ],
                    )),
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
              }),
            ),
          ),
        ),
      ],
    );
  }

  void _showCustomBhaDialog(BuildContext context, AppState app) {
    final nameCtrl = TextEditingController();
    final lenCtrl = TextEditingController(text: '28.0');
    final odCtrl = TextEditingController(text: '6.5');
    final idCtrl = TextEditingController(text: '2.813');
    final wtCtrl = TextEditingController(text: '90.0');
    final connCtrl = TextEditingController(text: 'NC46');
    final dpCtrl = TextEditingController(text: '0');
    String cat = 'Special';
    bool insertNow = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text(app.s.t('حفظ مكون BHA مخصص جديد', 'Save Custom BHA Component')),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(controller: nameCtrl, decoration: InputDecoration(labelText: app.s.t('اسم المكون *', 'Component Name *'))),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: cat,
                    decoration: InputDecoration(labelText: app.s.t('التصنيف', 'Category')),
                    items: const ['Bit', 'Motor', 'MWD', 'Stab', 'DC', 'Jar', 'HWDP', 'Sub', 'Special']
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) => setDlg(() => cat = v ?? 'Special'),
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: TextField(controller: odCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'OD (in)'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: idCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ID (in)'))),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: TextField(controller: lenCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Len (ft)'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: wtCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Wt (lb/ft)'))),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(child: TextField(controller: connCtrl, decoration: const InputDecoration(labelText: 'Connection'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: dpCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ΔP (psi)'))),
                  ]),
                  CheckboxListTile(
                    value: insertNow,
                    onChanged: (v) => setDlg(() => insertNow = v == true),
                    title: Text(app.s.t('إدراج المكون فوراً في BHA الحالي', 'Insert into active BHA now')),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(app.s.t('إلغاء', 'Cancel'))),
            ElevatedButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                app.addCustomBhaTool(
                  BhaComponent(
                    id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
                    name: nameCtrl.text.trim(),
                    category: cat,
                    odIn: double.tryParse(odCtrl.text) ?? 6.5,
                    idIn: double.tryParse(idCtrl.text) ?? 2.813,
                    weightLbFt: double.tryParse(wtCtrl.text) ?? 90.0,
                    lengthFt: double.tryParse(lenCtrl.text) ?? 28.0,
                    connection: connCtrl.text.trim(),
                    pressureDropPsi: double.tryParse(dpCtrl.text) ?? 0.0,
                  ),
                  alsoInsert: insertNow,
                );
                Navigator.pop(ctx);
              },
              child: Text(app.s.t('حفظ بالمكتبة', 'Save Tool')),
            ),
          ],
        ),
      ),
    );
  }
}
