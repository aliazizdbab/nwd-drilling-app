import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:nwd_drilling_app/core/auth/user_role.dart';
import 'package:nwd_drilling_app/core/engineering/api_catalog.dart';
import 'package:nwd_drilling_app/core/engineering/drilling_equations.dart';
import 'package:nwd_drilling_app/core/services/export_service.dart';
import 'package:nwd_drilling_app/core/state/app_state.dart';
import 'package:nwd_drilling_app/ui/theme/nwd_theme.dart';

/// Tab 12: Complete 4-Section Driller's Handbook (IFP Catalog, IADC Encyclopedia, IFP Tables, Live Formulas)
class HandbookScreen extends StatefulWidget {
  const HandbookScreen({super.key});

  @override
  State<HandbookScreen> createState() => _HandbookScreenState();
}

class _HandbookScreenState extends State<HandbookScreen> {
  int _sub = 0;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final well = app.activeWell;
    final s = app.s;

    final allSpecs = [...ApiCatalog.drillPipes, ...ApiCatalog.bhaComponents, ...ApiCatalog.casings];
    final filtered = allSpecs
        .where((p) =>
            p.name.toLowerCase().contains(_query.toLowerCase()) ||
            p.category.toLowerCase().contains(_query.toLowerCase()) ||
            p.connection.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    final tabs = [
      s.t('🔩 محرك بحث DP / DC', 'DP / DC Lookup'),
      s.t('📚 موسوعة الحفر IADC', 'IADC Encyclopedia'),
      s.t('📊 جداول IFP (A–H)', 'IFP Tables (A–H)'),
      s.t('🧮 القوانين الحية', 'Live Formulas'),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(tabs.length, (i) => ChoiceChip(
                label: Text(tabs[i]),
                selected: _sub == i,
                onSelected: (_) => setState(() => _sub = i),
              )),
        ),
        const SizedBox(height: 14),
        if (_sub == 0) ...[
          TextField(
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: s.t('ابحث بالقطر أو الوصلة (مثال: 5" أو NC50 أو DC أو 9 5/8)...', 'Search by size, category or connection...'),
            ),
            onChanged: (v) => setState(() => _query = v),
          ),
          const SizedBox(height: 12),
          SectionCard(
            title: s.t('كتالوج مواصفات API / IFP الشامل (${filtered.length})', 'Full API / IFP Pipe Catalog (${filtered.length})'),
            icon: Icons.menu_book,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 14,
                columns: const [
                  DataColumn(label: Text('Cat')),
                  DataColumn(label: Text('Spec')),
                  DataColumn(label: Text('OD / ID (in)')),
                  DataColumn(label: Text('Nom / Adj Wt')),
                  DataColumn(label: Text('Conn')),
                  DataColumn(label: Text('MUT (ft-lb)')),
                  DataColumn(label: Text('Cap (bbl/ft)')),
                  DataColumn(label: Text('Disp (bbl/ft)')),
                ],
                rows: filtered.map((p) {
                  return DataRow(cells: [
                    DataCell(Chip(label: Text(p.category))),
                    DataCell(Text(p.name)),
                    DataCell(Text('${p.odIn.toStringAsFixed(3)} / ${p.idIn.toStringAsFixed(3)}')),
                    DataCell(Text('${p.weightLbFt.toStringAsFixed(2)} / ${p.adjWeightLbFt.toStringAsFixed(2)}')),
                    DataCell(Text(p.connection)),
                    DataCell(Text(p.makeUpTorqueFtLb > 0 ? p.makeUpTorqueFtLb.toStringAsFixed(0) : '-')),
                    DataCell(Text(DrillingEquations.capacityBblPerFt(p.idIn).toStringAsFixed(5))),
                    DataCell(Text(DrillingEquations.openEndDisplacementBblPerFt(p.odIn, p.idIn).toStringAsFixed(5))),
                  ]);
                }).toList(),
              ),
            ),
          ),
        ],
        if (_sub == 1)
          ...ApiCatalog.iadcEncyclopedia.map((art) => SectionCard(
                title: '[${art.code}] ${app.isArabic ? art.titleAr : art.titleEn}',
                icon: Icons.school,
                trailing: Chip(label: Text(art.badge, style: const TextStyle(fontSize: 11))),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(app.isArabic ? art.summaryAr : art.summaryEn, style: const TextStyle(color: NwdColors.cyan)),
                    const SizedBox(height: 8),
                    ...(app.isArabic ? art.keyPointsAr : art.keyPointsEn).map((pt) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Text('• $pt'),
                        )),
                  ],
                ),
              )),
        if (_sub == 2) ...[
          SectionCard(
            title: s.t('جدول IFP قسم D — إزاحة مضخات الطين الثلاثية عند كفاءة 100% (bbl/stk)', 'IFP Section D — Triplex Pump Output at 100% Eff (bbl/stk)'),
            icon: Icons.table_chart,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columns: const [
                  DataColumn(label: Text('Liner (in)')),
                  DataColumn(label: Text('10" Stroke')),
                  DataColumn(label: Text('12" Stroke')),
                  DataColumn(label: Text('14" Stroke')),
                ],
                rows: ApiCatalog.ifpPumpTableD
                    .map((r) => DataRow(cells: [
                          DataCell(Text('${r['liner']}"', style: const TextStyle(color: NwdColors.cyan, fontWeight: FontWeight.bold))),
                          DataCell(Text('${r['stroke10']}')),
                          DataCell(Text('${r['stroke12']}')),
                          DataCell(Text('${r['stroke14']}')),
                        ]))
                    .toList(),
              ),
            ),
          ),
          SectionCard(
            title: s.t('درجات فولاذ المواسير (API Drill Pipe Grades) ومواد التثقيل', 'API Pipe Grades & Weighting Agents'),
            icon: Icons.layers,
            child: const Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                Chip(label: Text('E-75: 75,000 psi')),
                Chip(label: Text('X-95: 95,000 psi')),
                Chip(label: Text('G-105: 105,000 psi')),
                Chip(label: Text('S-135: 135,000 psi')),
                Chip(label: Text('Barite: SG 4.20 (35.0 ppg)')),
                Chip(label: Text('CaCO3: SG 2.70 (22.5 ppg)')),
                Chip(label: Text('Hematite: SG 5.00 (41.7 ppg)')),
              ],
            ),
          ),
        ],
        if (_sub == 3)
          SectionCard(
            title: s.t('القوانين الهندسية الحية (مطبّقة على البئر النشط ${well.name})', 'Live Engineering Formulas (Active Well ${well.name})'),
            icon: Icons.functions,
            child: Column(
              children: [
                _formulaRow('Hydrostatic Pressure', 'P_h = 0.052 × MW × TVD', '${well.hydrostaticPressurePsi.toStringAsFixed(0)} psi'),
                _formulaRow('Buoyancy Factor', 'BF = 1 − (MW / 65.44)', well.buoyancyFactor.toStringAsFixed(4)),
                _formulaRow('Internal Capacity', 'Cap = ID² / 1029.4', '${well.dpCapacityBblPerFt.toStringAsFixed(5)} bbl/ft'),
                _formulaRow('Annular Velocity', 'AV = (24.5 × GPM) / (Dh² − Dp²)', '${well.annularVelocityFtMin.toStringAsFixed(1)} ft/min'),
                _formulaRow('Bit Pressure Drop', 'ΔPb = (MW × Q²) / (10858 × TFA²)', '${well.bitPressureDropPsi.toStringAsFixed(0)} psi'),
                _formulaRow('ECD', 'ECD = MW + ΔPa / (0.052 × TVD)', '${well.ecdPpg.toStringAsFixed(2)} ppg'),
                _formulaRow('Triplex Output', 'Q = 0.000243 × L² × S × Eff', '${well.pumpOutputBblPerStk.toStringAsFixed(4)} bbl/stk'),
              ],
            ),
          ),
      ],
    );
  }

  Widget _formulaRow(String name, String formula, String liveVal) {
    return ListTile(
      dense: true,
      title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(formula, style: const TextStyle(fontFamily: 'monospace', color: NwdColors.textSecondary)),
      trailing: Text(liveVal, style: const TextStyle(color: NwdColors.cyan, fontWeight: FontWeight.bold, fontSize: 14)),
    );
  }
}

/// Tab 13: Collapsible Live Interactive Report + JSON Import/Export + Bilingual User Guide PDF
class LiveReportScreen extends StatefulWidget {
  const LiveReportScreen({super.key});

  @override
  State<LiveReportScreen> createState() => _LiveReportScreenState();
}

class _LiveReportScreenState extends State<LiveReportScreen> {
  bool _expandAll = true;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final rig = app.activeRig;
    final well = app.activeWell;
    final s = app.s;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionCard(
          title: s.t('التقرير التفاعلي اللحظي والتصدير والاستيراد', 'Interactive Live Report, Backup & Restore'),
          icon: Icons.assessment,
          trailing: Wrap(
            spacing: 6,
            children: [
              TextButton(onPressed: () => setState(() => _expandAll = true), child: Text(s.t('فتح الكل', 'Expand All'))),
              TextButton(onPressed: () => setState(() => _expandAll = false), child: Text(s.t('طي الكل', 'Collapse All'))),
            ],
          ),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: () => ExportService.printOrShareWellPdf(rig, well),
                icon: const Icon(Icons.picture_as_pdf),
                label: Text(s.t('تقرير العمليات PDF', 'Ops Report PDF')),
              ),
              OutlinedButton.icon(
                onPressed: ExportService.printUserGuidePdf,
                icon: const Icon(Icons.menu_book),
                label: Text(s.t('دليل المستخدم PDF', 'User Guide PDF')),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  final path = await ExportService.exportTallyToExcel(well);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Excel: $path')));
                  }
                },
                icon: const Icon(Icons.table_view),
                label: Text(s.t('تصدير جرد Excel', 'Export Tally Excel')),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: app.exportFullJsonBackup()));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(s.t('تم نسخ نسخة JSON الاحتياطية للحافظة', 'JSON Backup copied'))),
                    );
                  }
                },
                icon: const Icon(Icons.data_object),
                label: Text(s.t('تصدير JSON', 'Export JSON')),
              ),
              OutlinedButton.icon(
                onPressed: () => _showJsonImportDialog(context, app),
                icon: const Icon(Icons.restore),
                label: Text(s.t('استيراد JSON', 'Import JSON')),
              ),
            ],
          ),
        ),
        _collapsibleCard(
          key: ValueKey('well_$_expandAll'),
          initiallyExpanded: _expandAll,
          title: s.t('1. بيانات البئر والأعماق', '1. Well & Depths'),
          content: 'Rig: ${rig.name} | Field: ${well.fieldName} | Well: ${well.name} | Bit Run #${well.bitRunNo}\n'
              'Operation: ${well.currentOperation} | Bit: ${well.currentBitDepthFt.toStringAsFixed(1)} ft | Hole: ${well.holeDepthFt.toStringAsFixed(1)} ft | TD: ${well.targetDepthFt.toStringAsFixed(1)} ft | Shoe: ${well.casingShoeFt.toStringAsFixed(1)} ft | TVD: ${well.tvdFt.toStringAsFixed(1)} ft',
        ),
        _collapsibleCard(
          key: ValueKey('hyd_$_expandAll'),
          initiallyExpanded: _expandAll,
          title: s.t('2. الهيدروليكا والـ SPP والضخ', '2. Hydraulics, SPP & Pumping'),
          content: 'MW: ${well.mudWeightPpg} ppg | ECD: ${well.ecdPpg.toStringAsFixed(2)} ppg | Flow: ${well.flowRateGpm.toStringAsFixed(1)} GPM (${well.spm.toStringAsFixed(0)} SPM)\n'
              'Est SPP: ${well.sppBreakdown.totalSppPsi.toStringAsFixed(0)} psi (Bit: ${well.bitPressureDropPsi.toStringAsFixed(0)} psi, Motor: ${well.motorPressureDropPsi.toStringAsFixed(0)} psi, Ann: ${well.annularPressureLossPsi.toStringAsFixed(0)} psi)\n'
              'Surface→Bit: ${well.surfaceToBitStrokes.toStringAsFixed(0)} stk | Bottoms-Up: ${well.bottomsUpStrokes.toStringAsFixed(0)} stk | Full Circ: ${well.totalCircStrokes.toStringAsFixed(0)} stk',
        ),
        _collapsibleCard(
          key: ValueKey('str_$_expandAll'),
          initiallyExpanded: _expandAll,
          title: s.t('3. السلسلة والأوزان والـ BHA', '3. String, Hook Load & BHA'),
          content: 'BHA Len: ${well.bhaLengthFt.toStringAsFixed(1)} ft (${well.bha.length} components) | Tally Joints: ${well.tally.length}\n'
              'Air Wt: ${well.totalAirWeightKlb.toStringAsFixed(1)} klb | Buoyed Wt: ${well.buoyedStringWeightKlb.toStringAsFixed(1)} klb | Est HL: ${well.estimatedHookLoadKlb.toStringAsFixed(1)} klb',
        ),
        _collapsibleCard(
          key: ValueKey('sum_$_expandAll'),
          initiallyExpanded: _expandAll,
          title: s.t('4. الملخص الكامل القابل للنسخ', '4. Full Copyable Handover'),
          content: ExportService.buildWhatsAppHandover(rig, well),
        ),
      ],
    );
  }

  Widget _collapsibleCard({required Key key, required bool initiallyExpanded, required String title, required String content}) {
    return Card(
      key: key,
      margin: const EdgeInsets.only(bottom: 10),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, color: NwdColors.cyan)),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: SelectableText(content, style: const TextStyle(fontFamily: 'monospace', height: 1.5, fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }

  void _showJsonImportDialog(BuildContext context, AppState app) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.s.t('استيراد نسخة احتياطية JSON', 'Import JSON Backup')),
        content: SizedBox(
          width: 440,
          child: TextField(
            controller: ctrl,
            maxLines: 8,
            decoration: InputDecoration(
              hintText: app.s.t('ألصق محتوى نسخة JSON هنا...', 'Paste JSON backup payload here...'),
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(app.s.t('إلغاء', 'Cancel'))),
          ElevatedButton(
            onPressed: () async {
              try {
                final count = await app.importFullJsonBackup(ctrl.text);
                if (context.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('${app.s.t("تم استيراد الآبار بنجاح:", "Imported wells:")} $count')),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('JSON Error: $e')));
                }
              }
            },
            child: Text(app.s.t('استيراد', 'Restore')),
          ),
        ],
      ),
    );
  }
}

/// Tab 14: Admin, Google Sign-In, 5-Level RBAC, Audit Log & Auto-Updater
class AdminRbacScreen extends StatefulWidget {
  const AdminRbacScreen({super.key});

  @override
  State<AdminRbacScreen> createState() => _AdminRbacScreenState();
}

class _AdminRbacScreenState extends State<AdminRbacScreen> {
  double? _dlProgress;
  String? _updateMsg;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final user = app.currentUser;
    final s = app.s;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SectionCard(
          title: s.t('حساب المستخدم والمصادقة بحساب جوجل', 'Account & Google Sign-In'),
          icon: Icons.account_circle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(backgroundColor: NwdColors.cyan, child: Icon(Icons.person, color: NwdColors.bg)),
                title: Text('${user.displayName} (${user.email})'),
                subtitle: Text('${s.t("الصلاحية الحالية", "Current Role")}: ${user.role.label(app.isArabic)}'),
                trailing: ElevatedButton.icon(
                  onPressed: app.signInWithGoogle,
                  icon: const Icon(Icons.login),
                  label: Text(s.t('تسجيل الدخول بـ Google', 'Sign in with Google')),
                ),
              ),
              if (app.lastError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(app.lastError!, style: const TextStyle(color: NwdColors.amber, fontSize: 12)),
                ),
              if (!app.firebaseService.isReady) ...[
                const SizedBox(height: 8),
                Text(
                  s.t('وضع المعاينة المحلية (Offline): يمكنك تجربة المستويات الـ 5 أدناه:',
                      'Offline preview mode: switch between the 5 RBAC levels:'),
                  style: const TextStyle(color: NwdColors.textSecondary, fontSize: 12),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: UserRole.values.map((r) {
                    return ChoiceChip(
                      label: Text(r.label(app.isArabic)),
                      selected: user.role == r,
                      onSelected: (_) => app.switchLocalRole(r),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
        SectionCard(
          title: s.t('التحديث التلقائي للتطبيق (GitHub Releases — أندرويد وويندوز)', 'In-App Auto-Updater (Android & Windows)'),
          icon: Icons.system_update,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  ElevatedButton.icon(
                    onPressed: () async {
                      setState(() => _updateMsg = s.t('جارٍ التحقق من GitHub Releases...', 'Checking GitHub Releases...'));
                      try {
                        final info = await app.updaterService.checkForUpdate();
                        app.availableUpdate = info;
                        setState(() {
                          _updateMsg = info.hasUpdate
                              ? '${s.t("يتوفر إصدار جديد:", "New version available:")} v${info.latestVersion}'
                              : '${s.t("التطبيق محدث لآخر إصدار", "Up to date")} (v${info.currentVersion})';
                        });
                      } catch (e) {
                        setState(() => _updateMsg = e.toString());
                      }
                    },
                    icon: const Icon(Icons.refresh),
                    label: Text(s.t('التحقق من التحديثات الآن', 'Check for Updates')),
                  ),
                  if (app.availableUpdate?.hasUpdate == true)
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: NwdColors.emerald, foregroundColor: Colors.white),
                      onPressed: () async {
                        setState(() => _updateMsg = s.t('جارٍ تحميل التحديث...', 'Downloading update...'));
                        try {
                          final status = await app.updaterService.downloadAndInstall(
                            app.availableUpdate!,
                            onProgress: (p) => setState(() => _dlProgress = p),
                          );
                          setState(() => _updateMsg = status);
                        } catch (e) {
                          setState(() => _updateMsg = e.toString());
                        }
                      },
                      icon: const Icon(Icons.download),
                      label: Text(s.t('تحميل وتثبيت الآن', 'Download & Install')),
                    ),
                  if (app.updaterService.lastDownloadedFilePath != null)
                    OutlinedButton.icon(
                      onPressed: () async {
                        final status = await app.updaterService.triggerInstall(app.updaterService.lastDownloadedFilePath!);
                        setState(() => _updateMsg = status);
                      },
                      icon: const Icon(Icons.install_mobile),
                      label: Text(s.t('فتح شاشة التثبيت مرة أخرى', 'Launch Installer Again')),
                    ),
                ],
              ),
              if (_dlProgress != null) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(value: _dlProgress),
              ],
              if (_updateMsg != null) ...[
                const SizedBox(height: 8),
                Text(_updateMsg!, style: const TextStyle(color: NwdColors.cyan)),
              ],
            ],
          ),
        ),
        if (user.role.canManageUsers)
          SectionCard(
            title: s.t('إدارة المستخدمين وتوزيع الصلاحيات والحفارات', 'User RBAC & Rig Assignment'),
            icon: Icons.admin_panel_settings,
            child: Column(
              children: app.allUsers.map((u) {
                final canEditTarget = user.role.isDeveloper ||
                    (u.role != UserRole.developer && u.role != UserRole.generalManagement);
                return ListTile(
                  title: Text('${u.displayName} (${u.email})'),
                  subtitle: Text('${s.t("الحفارات المسندة", "Rigs")}: ${u.assignedRigIds.isEmpty ? "Personal Sandbox" : u.assignedRigIds.join(", ")}'),
                  trailing: canEditTarget
                      ? DropdownButton<UserRole>(
                          value: u.role,
                          items: user.role.assignableRoles
                              .map((r) => DropdownMenuItem(value: r, child: Text(r.label(app.isArabic))))
                              .toList(),
                          onChanged: (newRole) {
                            if (newRole != null) {
                              app.updateUserRoleAndRigs(
                                targetUid: u.uid,
                                newRole: newRole,
                                assignedRigIds: u.assignedRigIds.isEmpty ? [app.activeRig.id] : u.assignedRigIds,
                              );
                            }
                          },
                        )
                      : Chip(label: Text(u.role.label(app.isArabic))),
                );
              }).toList(),
            ),
          ),
        if (user.role.canViewAuditLog)
          SectionCard(
            title: s.t('سجل التدقيق غير القابل للتعديل (Audit Log)', 'Immutable Audit Log'),
            icon: Icons.fact_check,
            child: app.auditLogs.isEmpty
                ? Text(s.t('لا توجد سجلات بعد.', 'No audit entries yet.'), style: const TextStyle(color: NwdColors.textSecondary))
                : Column(
                    children: app.auditLogs.take(25).map((log) {
                      return ListTile(
                        dense: true,
                        leading: const Icon(Icons.history_edu, size: 18, color: NwdColors.amber),
                        title: Text('${log.action}  •  ${log.details}'),
                        subtitle: Text('${log.actorEmail} (${log.actorRole}) • ${log.targetPath}'),
                      );
                    }).toList(),
                  ),
          ),
      ],
    );
  }
}
