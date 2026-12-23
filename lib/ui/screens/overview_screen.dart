import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:nwd_drilling_app/core/engineering/api_catalog.dart';
import 'package:nwd_drilling_app/core/models/drilling_models.dart';
import 'package:nwd_drilling_app/core/services/export_service.dart';
import 'package:nwd_drilling_app/core/services/wits_service.dart';
import 'package:nwd_drilling_app/core/state/app_state.dart';
import 'package:nwd_drilling_app/core/units/unit_converter.dart';
import 'package:nwd_drilling_app/ui/theme/nwd_theme.dart';

class OverviewScreen extends StatelessWidget {
  final void Function(int tabIndex) onNavigateTab;

  const OverviewScreen({super.key, required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final rig = app.activeRig;
    final well = app.activeWell;
    final u = app.unitSystem;
    final s = app.s;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Rig & Well Selector Bar
        SectionCard(
          title: s.t('الحفارة والبئر النشط', 'Active Rig & Well'),
          icon: Icons.oil_barrel_rounded,
          trailing: Wrap(
            spacing: 4,
            children: [
              if (app.currentUser.role.canManageRigsAndWells)
                TextButton.icon(
                  onPressed: () => _showAddRigDialog(context, app),
                  icon: const Icon(Icons.add_business, size: 18),
                  label: Text(s.t('+ حفارة', '+ Rig')),
                ),
              if (app.currentUser.role.canEditWellSpecs)
                TextButton.icon(
                  onPressed: () => showDialog(
                    context: context,
                    builder: (_) => const _NewWellWizardDialog(),
                  ),
                  icon: const Icon(Icons.auto_fix_high, size: 18),
                  label: Text(s.t('معالج بئر جديد', 'Well Wizard')),
                ),
            ],
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 240,
                child: DropdownButtonFormField<String>(
                  initialValue: rig.id,
                  decoration: InputDecoration(labelText: s.t('الحفارة (Rig)', 'Rig')),
                  items: app.visibleRigs
                      .map((r) => DropdownMenuItem(value: r.id, child: Text('${r.name} — ${r.fieldName}')))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) app.selectRig(v);
                  },
                ),
              ),
              SizedBox(
                width: 220,
                child: DropdownButtonFormField<String>(
                  initialValue: well.id,
                  decoration: InputDecoration(labelText: s.t('البئر (Well)', 'Well')),
                  items: app.wellsForActiveRig
                      .map((w) => DropdownMenuItem(value: w.id, child: Text(w.name)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) app.selectWell(v);
                  },
                ),
              ),
              Chip(
                avatar: Icon(
                  well.isApprovedLocked ? Icons.lock : Icons.lock_open,
                  size: 16,
                  color: well.isApprovedLocked ? NwdColors.amber : NwdColors.emerald,
                ),
                label: Text(well.isApprovedLocked
                    ? s.t('معتمد ومقفول', 'Approved & Locked')
                    : s.t('نشط ومفتوح', 'Open / Active')),
              ),
              ActionChip(
                avatar: Icon(
                  Icons.sensors,
                  size: 16,
                  color: app.witsService.mode == WitsMode.off ? NwdColors.textSecondary : NwdColors.emerald,
                ),
                label: Text(
                  app.witsService.mode == WitsMode.off
                      ? s.t('حساسات WITS: متوقف', 'WITS: Off')
                      : 'WITS: ${app.witsService.mode.name.toUpperCase()}',
                ),
                onPressed: () => showDialog(context: context, builder: (_) => const _WitsTelemetryDialog()),
              ),
              if (app.currentUser.role.canApproveAndLock)
                ElevatedButton.icon(
                  onPressed: app.toggleApproveLockActiveWell,
                  icon: Icon(well.isApprovedLocked ? Icons.lock_open : Icons.verified_user, size: 18),
                  label: Text(well.isApprovedLocked
                      ? s.t('فك القفل', 'Unlock')
                      : s.t('اعتماد وقفل', 'Approve & Lock')),
                ),
            ],
          ),
        ),

        // Key Telemetry Grid
        LayoutBuilder(
          builder: (ctx, c) {
            final cols = c.maxWidth > 900 ? 4 : 2;
            return GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: c.maxWidth > 600 ? 2.2 : 1.55,
              children: [
                MetricTile(
                  label: s.t('عمق الدقاق الحالي', 'Current Bit Depth'),
                  value: UnitConverter.depth(well.currentBitDepthFt, u).toStringAsFixed(1),
                  unit: UnitConverter.depthUnit(u),
                  icon: Icons.vertical_align_bottom,
                ),
                MetricTile(
                  label: s.t('العمق الكلي (HD / TD)', 'Hole / Target Depth'),
                  value: '${UnitConverter.depth(well.holeDepthFt, u).toStringAsFixed(0)} / ${UnitConverter.depth(well.targetDepthFt, u).toStringAsFixed(0)}',
                  unit: UnitConverter.depthUnit(u),
                  accent: NwdColors.emerald,
                  icon: Icons.flag,
                ),
                MetricTile(
                  label: s.t('وزن الطين / ECD', 'MW / ECD'),
                  value: '${UnitConverter.mudWeight(well.mudWeightPpg, u).toStringAsFixed(2)} / ${UnitConverter.mudWeight(well.ecdPpg, u).toStringAsFixed(2)}',
                  unit: UnitConverter.mudWeightUnit(u),
                  accent: NwdColors.amber,
                  icon: Icons.water_drop,
                ),
                MetricTile(
                  label: s.t('التدفق / ضغط SPP المتوقع', 'Flow / Est SPP'),
                  value: '${UnitConverter.flowRate(well.flowRateGpm, u).toStringAsFixed(0)} / ${UnitConverter.pressure(well.sppBreakdown.totalSppPsi, u).toStringAsFixed(0)}',
                  unit: UnitConverter.pressureUnit(u),
                  icon: Icons.speed,
                ),
                MetricTile(
                  label: s.t('أشواط Bottoms-Up', 'Bottoms-Up Strokes'),
                  value: well.bottomsUpStrokes.toStringAsFixed(0),
                  unit: 'stk',
                  icon: Icons.loop,
                ),
                MetricTile(
                  label: s.t('الوزن المغمور / Hook Load', 'Buoyed / Est HL'),
                  value: '${UnitConverter.weightKlb(well.buoyedStringWeightKlb, u).toStringAsFixed(1)} / ${UnitConverter.weightKlb(well.estimatedHookLoadKlb, u).toStringAsFixed(1)}',
                  unit: UnitConverter.weightUnit(u),
                  accent: NwdColors.emerald,
                  icon: Icons.scale,
                ),
                MetricTile(
                  label: s.t('الضغط الهيدروستاتيكي', 'Hydrostatic Pressure'),
                  value: UnitConverter.pressure(well.hydrostaticPressurePsi, u).toStringAsFixed(0),
                  unit: UnitConverter.pressureUnit(u),
                  accent: NwdColors.amber,
                  icon: Icons.compress,
                ),
                MetricTile(
                  label: s.t('طول BHA / ستاندات متبقية', 'BHA Len / Rem STD'),
                  value: '${UnitConverter.depth(well.bhaLengthFt, u).toStringAsFixed(0)} / ${well.remainingStandsToTd.toStringAsFixed(1)}',
                  unit: 'STD',
                  icon: Icons.straighten,
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),

        // Quick Actions & Engineering Shortcuts
        SectionCard(
          title: s.t('أوامر سريعة وتقارير وحساسات', 'Quick Actions, Reports & Telemetry'),
          icon: Icons.bolt,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: () => onNavigateTab(6),
                icon: const Icon(Icons.monitor),
                label: Text(s.t('شاشة الحفار الكبيرة', 'Driller HUD')),
              ),
              ElevatedButton.icon(
                onPressed: () => showDialog(context: context, builder: (_) => const _WitsTelemetryDialog()),
                icon: const Icon(Icons.sensors),
                label: Text(s.t('قارئ WITS / WITSML', 'WITS Telemetry')),
              ),
              ElevatedButton.icon(
                onPressed: () => onNavigateTab(10),
                icon: const Icon(Icons.shield),
                label: Text(s.t('ورقة القتل والهندسة', 'Kill Sheet & Eng')),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  final text = ExportService.buildWhatsAppHandover(rig, well);
                  await Clipboard.setData(ClipboardData(text: text));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(s.t('تم نسخ ملخص تسليم الوردية للواتساب', 'WhatsApp handover copied'))),
                    );
                  }
                },
                icon: const Icon(Icons.chat),
                label: Text(s.t('تسليم الوردية WhatsApp', 'WhatsApp Handover')),
              ),
              ElevatedButton.icon(
                onPressed: () => ExportService.printOrShareWellPdf(rig, well),
                icon: const Icon(Icons.picture_as_pdf),
                label: Text(s.t('تقرير PDF', 'PDF Report')),
              ),
              OutlinedButton.icon(
                onPressed: ExportService.printUserGuidePdf,
                icon: const Icon(Icons.menu_book),
                label: Text(s.t('دليل المستخدم PDF', 'User Guide PDF')),
              ),
            ],
          ),
        ),

        // Multi-Rig Overview Table for Supervisor / General Management / Developer
        if (app.currentUser.role.canViewAllRigs)
          SectionCard(
            title: s.t('مراقبة جميع الحفارات والآبار (${app.visibleRigs.length} حفارات)', 'All Rigs & Wells Monitor (${app.visibleRigs.length} Rigs)'),
            icon: Icons.hub,
            child: Column(
              children: app.allVisibleWells.map((w) {
                final parentRig = app.visibleRigs.firstWhere((r) => r.id == w.rigId, orElse: () => rig);
                return ListTile(
                  dense: true,
                  leading: Icon(
                    w.isApprovedLocked ? Icons.verified : Icons.engineering,
                    color: w.isApprovedLocked ? NwdColors.amber : NwdColors.cyan,
                  ),
                  title: Text('${parentRig.name}  •  ${w.name} (${w.fieldName})'),
                  subtitle: Text(
                    '${w.currentOperation} | Bit: ${w.currentBitDepthFt.toStringAsFixed(0)} ft | MW: ${w.mudWeightPpg} ppg | ECD: ${w.ecdPpg.toStringAsFixed(2)} ppg | SPP: ${w.sppBreakdown.totalSppPsi.toStringAsFixed(0)} psi',
                  ),
                  trailing: TextButton(
                    onPressed: () {
                      app.selectRig(w.rigId);
                      app.selectWell(w.id);
                    },
                    child: Text(s.t('فتح', 'Open')),
                  ),
                );
              }).toList(),
            ),
          ),
      ],
    );
  }

  void _showAddRigDialog(BuildContext context, AppState app) {
    final nameCtrl = TextEditingController();
    final fieldCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.s.t('إضافة حفارة جديدة', 'Add New Rig')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: InputDecoration(labelText: app.s.t('اسم الحفارة (مثل NWD Rig-305)', 'Rig Name'))),
            const SizedBox(height: 10),
            TextField(controller: fieldCtrl, decoration: InputDecoration(labelText: app.s.t('اسم الحقل', 'Field Name'))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(app.s.t('إلغاء', 'Cancel'))),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.trim().isNotEmpty) {
                app.addRig(name: nameCtrl.text.trim(), fieldName: fieldCtrl.text.trim());
                Navigator.pop(ctx);
              }
            },
            child: Text(app.s.t('حفظ', 'Save')),
          ),
        ],
      ),
    );
  }
}

/// Multi-step New Well Setup Wizard (matching wiz_modal from index (4).html)
class _NewWellWizardDialog extends StatefulWidget {
  const _NewWellWizardDialog();

  @override
  State<_NewWellWizardDialog> createState() => _NewWellWizardDialogState();
}

class _NewWellWizardDialogState extends State<_NewWellWizardDialog> {
  int _step = 0;
  final _nameCtrl = TextEditingController(text: 'NWD-New-01');
  final _fieldCtrl = TextEditingController(text: 'North Field');
  final _tdCtrl = TextEditingController(text: '10500');
  final _hdCtrl = TextEditingController(text: '5200');
  final _csCtrl = TextEditingController(text: '5200');
  final _mwCtrl = TextEditingController(text: '10.5');
  final _linerCtrl = TextEditingController(text: '6.0');
  double _holeSize = 8.5;
  PipeSpec _dp = ApiCatalog.drillPipes[12]; // 5" 19.5#
  PipeSpec _csg = ApiCatalog.casings[2]; // 9 5/8" 47#

  @override
  void dispose() {
    for (final c in [_nameCtrl, _fieldCtrl, _tdCtrl, _hdCtrl, _csCtrl, _mwCtrl, _linerCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppState>();
    final s = app.s;

    return AlertDialog(
      title: Text('${s.t("معالج تأسيس بئر جديد", "New Well Wizard")} (${_step + 1}/2)'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: _step == 0
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: _nameCtrl, decoration: InputDecoration(labelText: s.t('اسم البئر *', 'Well Name *'))),
                    const SizedBox(height: 10),
                    TextField(controller: _fieldCtrl, decoration: InputDecoration(labelText: s.t('الحقل', 'Field'))),
                    const SizedBox(height: 10),
                    TextField(controller: _tdCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.t('العمق الكلي المستهدف TD (ft)', 'Target Depth TD (ft)'))),
                    const SizedBox(height: 10),
                    TextField(controller: _hdCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.t('عمق الحفرة الحالي HD (ft)', 'Current Hole Depth (ft)'))),
                    const SizedBox(height: 10),
                    TextField(controller: _csCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.t('عمق حذاء الغلاف Casing Shoe (ft)', 'Casing Shoe Depth (ft)'))),
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<double>(
                      initialValue: _holeSize,
                      decoration: InputDecoration(labelText: s.t('حجم الحفرة (in)', 'Hole Size (in)')),
                      items: ApiCatalog.commonHoleSizes.map((h) => DropdownMenuItem(value: h, child: Text('$h"'))).toList(),
                      onChanged: (v) => setState(() => _holeSize = v ?? 8.5),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<PipeSpec>(
                      initialValue: _dp,
                      decoration: InputDecoration(labelText: s.t('مواسير الحفر DP', 'Drill Pipe')),
                      items: ApiCatalog.drillPipes.map((p) => DropdownMenuItem(value: p, child: Text(p.name))).toList(),
                      onChanged: (v) => setState(() => _dp = v ?? _dp),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<PipeSpec>(
                      initialValue: _csg,
                      decoration: InputDecoration(labelText: s.t('الغلاف الأخير Casing', 'Last Casing')),
                      items: ApiCatalog.casings.map((p) => DropdownMenuItem(value: p, child: Text(p.name))).toList(),
                      onChanged: (v) => setState(() => _csg = v ?? _csg),
                    ),
                    const SizedBox(height: 10),
                    TextField(controller: _mwCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.t('وزن الطين (ppg)', 'Mud Weight (ppg)'))),
                    const SizedBox(height: 10),
                    TextField(controller: _linerCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: s.t('حجم لاينر المضخة (in)', 'Pump Liner (in)'))),
                  ],
                ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.t('إلغاء', 'Cancel'))),
        if (_step == 1)
          OutlinedButton(onPressed: () => setState(() => _step = 0), child: Text(s.t('◀ السابق', 'Back'))),
        if (_step == 0)
          ElevatedButton(onPressed: () => setState(() => _step = 1), child: Text(s.t('التالي ▶', 'Next'))),
        if (_step == 1)
          ElevatedButton.icon(
            onPressed: () {
              final hd = double.tryParse(_hdCtrl.text) ?? 5200;
              final well = WellModel.sample(
                id: 'well_${DateTime.now().millisecondsSinceEpoch}',
                rigId: app.activeRig.id,
                name: _nameCtrl.text.trim().isEmpty ? 'New-Well' : _nameCtrl.text.trim(),
              ).copyWith(
                fieldName: _fieldCtrl.text.trim(),
                targetDepthFt: double.tryParse(_tdCtrl.text) ?? 10500,
                holeDepthFt: hd,
                currentBitDepthFt: hd,
                tvdFt: hd * 0.98,
                casingShoeFt: double.tryParse(_csCtrl.text) ?? 5200,
                holeSizeIn: _holeSize,
                dpOdIn: _dp.odIn,
                dpIdIn: _dp.idIn,
                dpWeightLbFt: _dp.weightLbFt,
                dpGrade: _dp.grade,
                casingIdIn: _csg.idIn,
                mudWeightPpg: double.tryParse(_mwCtrl.text) ?? 10.5,
                linerIn: double.tryParse(_linerCtrl.text) ?? 6.0,
              );
              app.addWellFromWizard(well);
              Navigator.pop(context);
            },
            icon: const Icon(Icons.check),
            label: Text(s.t('اعتماد وإنهاء', 'Create Well')),
          ),
      ],
    );
  }
}

/// Live WITS Level-0 / WITSML Telemetry Reader & Simulator Dialog
class _WitsTelemetryDialog extends StatefulWidget {
  const _WitsTelemetryDialog();

  @override
  State<_WitsTelemetryDialog> createState() => _WitsTelemetryDialogState();
}

class _WitsTelemetryDialogState extends State<_WitsTelemetryDialog> {
  final _urlCtrl = TextEditingController(text: 'ws://192.168.1.100:8080/wits');
  String? _statusMsg;

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final wits = app.witsService;
    final pkt = wits.lastPacket;
    final s = app.s;

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.sensors, color: NwdColors.cyan),
          const SizedBox(width: 8),
          Text(s.t('قارئ حساسات WITS / WITSML الحي', 'WITS / WITSML Live Telemetry')),
        ],
      ),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _urlCtrl,
                decoration: InputDecoration(
                  labelText: s.t('رابط WebSocket لخادم الحفارة (WITS / JSON)', 'Rig Telemetry WebSocket URL'),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(backgroundColor: NwdColors.emerald, foregroundColor: Colors.white),
                    onPressed: () {
                      final w = app.activeWell;
                      wits.startSimulator(
                        startDepthFt: w.currentBitDepthFt,
                        baseSpm: w.spm,
                        baseWob: w.actualWobKlb,
                        basePitBbl: w.actualPitVolBbl,
                        onPacket: (p) {
                          app.applyWitsPacket(p);
                          if (mounted) setState(() {});
                        },
                      );
                      setState(() => _statusMsg = s.t('محاكي الحساسات WITS Level-0 نشط الآن', 'WITS Simulator Active'));
                    },
                    icon: const Icon(Icons.play_arrow),
                    label: Text(s.t('تشغيل المحاكي الحي', 'Start Simulator')),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      setState(() => _statusMsg = s.t('جارٍ الاتصال...', 'Connecting...'));
                      await wits.connectWebSocket(
                        _urlCtrl.text.trim(),
                        onPacket: (p) {
                          app.applyWitsPacket(p);
                          if (mounted) setState(() {});
                        },
                        onError: (e) {
                          if (mounted) setState(() => _statusMsg = e);
                        },
                      );
                    },
                    icon: const Icon(Icons.cable),
                    label: Text(s.t('اتصال WebSocket', 'Connect WS')),
                  ),
                  if (wits.mode != WitsMode.off)
                    OutlinedButton.icon(
                      onPressed: () async {
                        await wits.stop();
                        if (mounted) setState(() => _statusMsg = s.t('تم إيقاف البث', 'Stream stopped'));
                      },
                      icon: const Icon(Icons.stop, color: NwdColors.red),
                      label: Text(s.t('إيقاف', 'Stop')),
                    ),
                ],
              ),
              if (_statusMsg != null) ...[
                const SizedBox(height: 8),
                Text(_statusMsg!, style: const TextStyle(color: NwdColors.amber, fontSize: 12)),
              ],
              if (pkt != null) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Chip(label: Text('Bit: ${pkt.bitDepthFt?.toStringAsFixed(1) ?? "-"} ft')),
                    Chip(label: Text('WOB: ${pkt.wobKlb?.toStringAsFixed(1) ?? "-"} klb')),
                    Chip(label: Text('SPM: ${pkt.spm?.toStringAsFixed(0) ?? "-"}')),
                    Chip(label: Text('SPP: ${pkt.sppPsi?.toStringAsFixed(0) ?? "-"} psi')),
                    Chip(label: Text('Pit: ${pkt.pitVolBbl?.toStringAsFixed(1) ?? "-"} bbl')),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: NwdColors.bg, borderRadius: BorderRadius.circular(8)),
                  child: Text(pkt.rawFrame, style: const TextStyle(fontFamily: 'monospace', fontSize: 11, color: NwdColors.cyan)),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(s.t('إغلاق', 'Close'))),
      ],
    );
  }
}
