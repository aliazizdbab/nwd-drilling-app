import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:nwd_drilling_app/core/services/export_service.dart';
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
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (app.currentUser.role.canManageRigsAndWells)
                TextButton.icon(
                  onPressed: () => _showAddRigDialog(context, app),
                  icon: const Icon(Icons.add_business, size: 18),
                  label: Text(s.t('+ حفارة', '+ Rig')),
                ),
              if (app.currentUser.role.canEditWellSpecs)
                TextButton.icon(
                  onPressed: () => _showAddWellDialog(context, app),
                  icon: const Icon(Icons.add_circle_outline, size: 18),
                  label: Text(s.t('+ بئر', '+ Well')),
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
            final cols = c.maxWidth > 900 ? 4 : (c.maxWidth > 550 ? 2 : 2);
            return GridView.count(
              crossAxisCount: cols,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: c.maxWidth > 600 ? 2.2 : 1.6,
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
                  label: s.t('معدل الضخ / السرعة الحلقية', 'Flow / AV'),
                  value: '${UnitConverter.flowRate(well.flowRateGpm, u).toStringAsFixed(0)} / ${UnitConverter.velocity(well.annularVelocityFtMin, u).toStringAsFixed(0)}',
                  unit: UnitConverter.flowRateUnit(u),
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
                  label: s.t('طول الـ BHA / موقف المواسير', 'BHA Len / Stands Out'),
                  value: '${UnitConverter.depth(well.bhaLengthFt, u).toStringAsFixed(1)} / ${well.standsOut}',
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
          title: s.t('أوامر سريعة وتقارير', 'Quick Actions & Reports'),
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
                      SnackBar(content: Text(s.t('تم نسخ ملخص تسليم الوردية للواتساب', 'WhatsApp handover copied to clipboard'))),
                    );
                  }
                },
                icon: const Icon(Icons.chat),
                label: Text(s.t('ملخص تسليم الوردية WhatsApp', 'WhatsApp Handover')),
              ),
              ElevatedButton.icon(
                onPressed: () => ExportService.printOrShareWellPdf(rig, well),
                icon: const Icon(Icons.picture_as_pdf),
                label: Text(s.t('تقرير PDF شامل', 'PDF Report')),
              ),
              ElevatedButton.icon(
                onPressed: () => onNavigateTab(12),
                icon: const Icon(Icons.assessment),
                label: Text(s.t('التقرير التفاعلي', 'Live Report')),
              ),
            ],
          ),
        ),

        // Multi-Rig Overview Table for Supervisor / General Management / Developer
        if (app.currentUser.role.canViewAllRigs)
          SectionCard(
            title: s.t('نظرة عامة على جميع الحفارات والآبار (${app.visibleRigs.length} حفارات)', 'All Rigs & Wells Monitor (${app.visibleRigs.length} Rigs)'),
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
                    '${w.currentOperation} | Bit: ${w.currentBitDepthFt.toStringAsFixed(0)} ft | MW: ${w.mudWeightPpg} ppg | ECD: ${w.ecdPpg.toStringAsFixed(2)} ppg',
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

  void _showAddWellDialog(BuildContext context, AppState app) {
    final nameCtrl = TextEditingController();
    final fieldCtrl = TextEditingController(text: app.activeRig.fieldName);
    final tdCtrl = TextEditingController(text: '10500');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.s.t('تأسيس بئر جديد على ${app.activeRig.name}', 'New Well on ${app.activeRig.name}')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, decoration: InputDecoration(labelText: app.s.t('اسم البئر', 'Well Name'))),
            const SizedBox(height: 10),
            TextField(controller: fieldCtrl, decoration: InputDecoration(labelText: app.s.t('الحقل', 'Field'))),
            const SizedBox(height: 10),
            TextField(
              controller: tdCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: app.s.t('العمق المستهدف TD (ft)', 'Target Depth (ft)')),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(app.s.t('إلغاء', 'Cancel'))),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.trim().isNotEmpty) {
                app.addWell(
                  rigId: app.activeRig.id,
                  name: nameCtrl.text.trim(),
                  fieldName: fieldCtrl.text.trim(),
                  targetDepthFt: double.tryParse(tdCtrl.text) ?? 10000,
                );
                Navigator.pop(ctx);
              }
            },
            child: Text(app.s.t('تأسيس', 'Create')),
          ),
        ],
      ),
    );
  }
}
