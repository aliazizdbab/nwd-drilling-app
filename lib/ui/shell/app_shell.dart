import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nwd_drilling_app/core/state/app_state.dart';
import 'package:nwd_drilling_app/core/units/unit_converter.dart';
import 'package:nwd_drilling_app/ui/screens/ai_agents_screen.dart';
import 'package:nwd_drilling_app/ui/screens/driller_alerts_well_journal_screens.dart';
import 'package:nwd_drilling_app/ui/screens/engineering_suite_screen.dart';
import 'package:nwd_drilling_app/ui/screens/handbook_report_admin_screens.dart';
import 'package:nwd_drilling_app/ui/screens/hydraulics_trip_pump_screens.dart';
import 'package:nwd_drilling_app/ui/screens/overview_screen.dart';
import 'package:nwd_drilling_app/ui/screens/tally_bha_screens.dart';
import 'package:nwd_drilling_app/ui/theme/nwd_theme.dart';
import 'package:nwd_drilling_app/ui/widgets/floating_calculator_dialog.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;

    final navItems = [
      (s.overview, Icons.dashboard_rounded),
      (s.tally, Icons.format_list_numbered),
      (s.bha, Icons.build_circle),
      (s.capacity, Icons.water_drop),
      (s.trip, Icons.swap_vert_circle),
      (s.pump, Icons.timer),
      (s.driller, Icons.monitor),
      (s.alerts, Icons.notifications_active),
      (s.wellSchematic, Icons.architecture),
      (s.journal, Icons.edit_note),
      (s.engineering, Icons.calculate),
      (s.handbook, Icons.menu_book),
      (s.liveReport, Icons.assessment),
      (s.aiAgents, Icons.smart_toy),
      (s.adminPanel, Icons.admin_panel_settings),
    ];

    final screens = <Widget>[
      OverviewScreen(onNavigateTab: (i) => setState(() => _index = i)),
      const TallyScreen(),
      const BhaScreen(),
      const HydraulicsScreen(),
      const TripSheetScreen(),
      const PumpTimerScreen(),
      const DrillerHudScreen(),
      const AlertsCenterScreen(),
      const WellSchematicScreen(),
      const JournalScreen(),
      const EngineeringSuiteScreen(),
      const HandbookScreen(),
      const LiveReportScreen(),
      const AiAgentsScreen(),
      const AdminRbacScreen(),
    ];

    final isWide = MediaQuery.of(context).size.width >= 900;
    final syncColor = switch (app.syncStatus) {
      SyncStatus.synced => NwdColors.emerald,
      SyncStatus.syncing => NwdColors.cyan,
      SyncStatus.pendingChanges => NwdColors.amber,
      SyncStatus.offline => NwdColors.textSecondary,
    };

    return Directionality(
      textDirection: app.isArabic ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              ClipOval(
                child: Image.asset(
                  'assets/images/nwd_icon.png',
                  width: 30,
                  height: 30,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  '${s.appTitle} — ${app.activeWell.name}',
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          actions: [
            // Sync Status Pill
            Tooltip(
              message: app.syncStatus.name,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Icon(
                  app.syncStatus == SyncStatus.offline ? Icons.cloud_off : Icons.cloud_done,
                  color: syncColor,
                  size: 20,
                ),
              ),
            ),
            // Unit Switcher
            TextButton(
              onPressed: app.toggleUnitSystem,
              child: Text(
                app.unitSystem == UnitSystem.oilfield ? 'API' : 'METRIC',
                style: const TextStyle(color: NwdColors.amber, fontWeight: FontWeight.bold),
              ),
            ),
            // Language Switcher
            TextButton(
              onPressed: app.toggleLanguage,
              child: Text(
                app.isArabic ? 'EN' : 'عربي',
                style: const TextStyle(color: NwdColors.cyan, fontWeight: FontWeight.bold),
              ),
            ),
            // Floating Calculator
            IconButton(
              tooltip: s.t('الحاسبة وحاسبة Hi-Vis', 'Calculator & Hi-Vis'),
              onPressed: () => showDialog(
                context: context,
                builder: (_) => const FloatingCalculatorDialog(),
              ),
              icon: const Icon(Icons.calculate_outlined),
            ),
            // Role Badge -> jumps to Admin/Auth screen
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: ActionChip(
                avatar: const Icon(Icons.verified_user, size: 16, color: NwdColors.cyan),
                label: Text(app.currentUser.role.label(app.isArabic), style: const TextStyle(fontSize: 12)),
                onPressed: () => setState(() => _index = 14),
              ),
            ),
          ],
        ),
        drawer: isWide
            ? null
            : Drawer(
                backgroundColor: NwdColors.surface,
                child: SafeArea(
                  child: ListView.builder(
                    itemCount: navItems.length,
                    itemBuilder: (ctx, i) => ListTile(
                      selected: _index == i,
                      selectedTileColor: NwdColors.cyan.withValues(alpha: 0.15),
                      leading: Icon(navItems[i].$2, color: _index == i ? NwdColors.cyan : NwdColors.textSecondary),
                      title: Text(navItems[i].$1),
                      onTap: () {
                        setState(() => _index = i);
                        Navigator.pop(ctx);
                      },
                    ),
                  ),
                ),
              ),
        body: app.isLoading
            ? const Center(child: CircularProgressIndicator())
            : Row(
                children: [
                  if (isWide)
                    Container(
                      width: 220,
                      color: NwdColors.surface,
                      child: ListView.builder(
                        itemCount: navItems.length,
                        itemBuilder: (ctx, i) => ListTile(
                          dense: true,
                          selected: _index == i,
                          selectedTileColor: NwdColors.cyan.withValues(alpha: 0.16),
                          leading: Icon(navItems[i].$2, size: 20, color: _index == i ? NwdColors.cyan : NwdColors.textSecondary),
                          title: Text(
                            navItems[i].$1,
                            style: TextStyle(
                              fontWeight: _index == i ? FontWeight.bold : FontWeight.normal,
                              color: _index == i ? NwdColors.cyan : NwdColors.textPrimary,
                            ),
                          ),
                          onTap: () => setState(() => _index = i),
                        ),
                      ),
                    ),
                  Expanded(child: screens[_index]),
                ],
              ),
      ),
    );
  }
}
