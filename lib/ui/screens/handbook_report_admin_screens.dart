import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:nwd_drilling_app/core/auth/user_role.dart';
import 'package:nwd_drilling_app/core/engineering/api_catalog.dart';
import 'package:nwd_drilling_app/core/engineering/drilling_equations.dart';
import 'package:nwd_drilling_app/core/services/export_service.dart';
import 'package:nwd_drilling_app/core/state/app_state.dart';
import 'package:nwd_drilling_app/ui/theme/nwd_theme.dart';

/// Tab 12: Driller's Handbook & IFP/API Reference Search
class HandbookScreen extends StatefulWidget {
  const HandbookScreen({super.key});

  @override
  State<HandbookScreen> createState() => _HandbookScreenState();
}

class _HandbookScreenState extends State<HandbookScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final allSpecs = [...ApiCatalog.drillPipes, ...ApiCatalog.bhaComponents, ...ApiCatalog.casings];
    final filtered = allSpecs
        .where((p) => p.name.toLowerCase().contains(_query.toLowerCase()) || p.category.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: s.t('ابحث في مواصفات DP / DC / Casing (مثال: 5" أو DC أو 9 5/8)...', 'Search DP / DC / Casing specs...'),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 14),
        SectionCard(
          title: s.t('جداول API / IFP المرجعية (${filtered.length})', 'API / IFP Spec Tables (${filtered.length})'),
          icon: Icons.menu_book,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Cat')),
                DataColumn(label: Text('Spec')),
                DataColumn(label: Text('OD (in)')),
                DataColumn(label: Text('ID (in)')),
                DataColumn(label: Text('Wt (lb/ft)')),
                DataColumn(label: Text('Cap (bbl/ft)')),
                DataColumn(label: Text('Disp (bbl/ft)')),
              ],
              rows: filtered.map((p) {
                return DataRow(cells: [
                  DataCell(Chip(label: Text(p.category))),
                  DataCell(Text(p.name)),
                  DataCell(Text(p.odIn.toStringAsFixed(3))),
                  DataCell(Text(p.idIn.toStringAsFixed(3))),
                  DataCell(Text(p.weightLbFt.toStringAsFixed(2))),
                  DataCell(Text(DrillingEquations.capacityBblPerFt(p.idIn).toStringAsFixed(5))),
                  DataCell(Text(DrillingEquations.openEndDisplacementBblPerFt(p.odIn, p.idIn).toStringAsFixed(5))),
                ]);
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}

/// Tab 13: Live Interactive Report & Backup
class LiveReportScreen extends StatelessWidget {
  const LiveReportScreen({super.key});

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
          title: s.t('التقرير التفاعلي اللحظي والنسخ الاحتياطي', 'Interactive Live Report & Export'),
          icon: Icons.assessment,
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                onPressed: () => ExportService.printOrShareWellPdf(rig, well),
                icon: const Icon(Icons.picture_as_pdf),
                label: Text(s.t('طباعة / PDF', 'Print / PDF')),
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
                label: Text(s.t('نسخ احتياطي JSON', 'Copy JSON Backup')),
              ),
            ],
          ),
        ),
        SectionCard(
          title: s.t('ملخص العمليات الحالي', 'Live Executive Summary'),
          icon: Icons.summarize,
          child: SelectableText(
            ExportService.buildWhatsAppHandover(rig, well),
            style: const TextStyle(fontFamily: 'monospace', height: 1.5),
          ),
        ),
      ],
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
        // Google Sign-In & Current Account Card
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
                  s.t('وضع المعاينة المحلية (Offline): يمكنك تجربة المستويات الـ 5 أدناه قبل ربط مشروع Firebase:',
                      'Offline preview mode: switch between the 5 RBAC levels to verify permissions:'),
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

        // Auto-Updater (GitHub Releases)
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
                        try {
                          await app.updaterService.downloadAndInstall(
                            app.availableUpdate!,
                            onProgress: (p) => setState(() => _dlProgress = p),
                          );
                        } catch (e) {
                          setState(() => _updateMsg = e.toString());
                        }
                      },
                      icon: const Icon(Icons.download),
                      label: Text(s.t('تحميل وتثبيت الآن', 'Download & Install')),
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

        // User & Role Management (General Management & Developer)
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
                                assignedRigIds: u.assignedRigIds.isEmpty
                                    ? [app.activeRig.id]
                                    : u.assignedRigIds,
                              );
                            }
                          },
                        )
                      : Chip(label: Text(u.role.label(app.isArabic))),
                );
              }).toList(),
            ),
          ),

        // Immutable Audit Log (Supervisor / GM / Developer)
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
