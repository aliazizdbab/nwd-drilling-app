import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'package:nwd_drilling_app/core/engineering/api_catalog.dart';
import 'package:nwd_drilling_app/core/engineering/drilling_equations.dart';
import 'package:nwd_drilling_app/core/models/drilling_models.dart';
import 'package:nwd_drilling_app/core/services/export_service.dart';
import 'package:nwd_drilling_app/core/state/app_state.dart';
import 'package:nwd_drilling_app/ui/theme/nwd_theme.dart';

/// Tab 11: Complete 7-Module Drilling Engineering Suite (Full index (4).html Parity)
class EngineeringSuiteScreen extends StatefulWidget {
  const EngineeringSuiteScreen({super.key});

  @override
  State<EngineeringSuiteScreen> createState() => _EngineeringSuiteScreenState();
}

class _EngineeringSuiteScreenState extends State<EngineeringSuiteScreen> {
  int _sub = 0;

  // 1. Kill Sheet
  String _ksMethod = 'Wait & Weight';
  final _ksOmw = TextEditingController(text: '10.8');
  final _ksLot = TextEditingController(text: '14.5');
  final _ksTvd = TextEditingController(text: '8350');
  final _ksShoeTvd = TextEditingController(text: '5200');
  final _ksSidpp = TextEditingController(text: '450');
  final _ksSicp = TextEditingController(text: '620');
  final _ksScrP = TextEditingController(text: '580');
  final _ksGain = TextEditingController(text: '18');
  final _ksStrStk = TextEditingController(text: '1450');

  // 2. Pills & Balanced Plug
  final _plVol = TextEditingController(text: '35');
  final _plCurStk = TextEditingController(text: '0');
  final _plBot = TextEditingController(text: '8420');
  final _plLen = TextEditingController(text: '300');
  final _plExc = TextEditingController(text: '25');
  final _plSpc = TextEditingController(text: '20');

  // 3. Stuck Pipe
  bool _stSyncWellDp = true;
  final _stOd = TextEditingController(text: '5.0');
  final _stId = TextEditingController(text: '4.276');
  final _stPull = TextEditingController(text: '50');
  final _stStretch = TextEditingController(text: '14');
  final _stSf = TextEditingController(text: '85');
  String _stGrade = 'G-105';
  String _stMove = 'None';
  String _stCirc = 'Free';

  // 4. Mud Weight-Up, Dilution & Dry-Pipe Slug
  String _mdAgentId = 'barite';
  final _mdSackWt = TextEditingController(text: '100');
  final _mdVol = TextEditingController(text: '500');
  final _mdTarget = TextEditingController(text: '12.0');
  final _mdDilTarget = TextEditingController(text: '10.0');
  final _mdDilBase = TextEditingController(text: '8.33');
  final _mdSlugMw = TextEditingController(text: '13.5');
  final _mdSlugStds = TextEditingController(text: '2');

  // 5. Primary Casing Cementing (Lead + Tail + Shoe Track + Buoyancy)
  final _cmHole = TextEditingController(text: '12.25');
  final _cmCsgOd = TextEditingController(text: '9.625');
  final _cmCsgId = TextEditingController(text: '8.681');
  final _cmCsgWt = TextEditingController(text: '47.0');
  final _cmLen = TextEditingController(text: '5200');
  final _cmShoeTrack = TextEditingController(text: '80');
  final _cmTopLead = TextEditingController(text: '0');
  final _cmTopTail = TextEditingController(text: '4200');
  final _cmLeadMw = TextEditingController(text: '12.5');
  final _cmTailMw = TextEditingController(text: '15.8');
  final _cmExc = TextEditingController(text: '30');

  // 6. Multi-Station Cumulative Survey + MD -> TVD Interpolator
  final _svInMd = TextEditingController(text: '9000');
  final _svInInc = TextEditingController(text: '18.5');
  final _svInAzi = TextEditingController(text: '125');
  final _svQueryMd = TextEditingController(text: '7000');

  // 7. Shift Handover
  final _hoNote = TextEditingController();
  final _hoNext = TextEditingController();

  @override
  void dispose() {
    for (final c in [
      _ksOmw, _ksLot, _ksTvd, _ksShoeTvd, _ksSidpp, _ksSicp, _ksScrP, _ksGain, _ksStrStk,
      _plVol, _plCurStk, _plBot, _plLen, _plExc, _plSpc,
      _stOd, _stId, _stPull, _stStretch, _stSf,
      _mdSackWt, _mdVol, _mdTarget, _mdDilTarget, _mdDilBase, _mdSlugMw, _mdSlugStds,
      _cmHole, _cmCsgOd, _cmCsgId, _cmCsgWt, _cmLen, _cmShoeTrack, _cmTopLead, _cmTopTail, _cmLeadMw, _cmTailMw, _cmExc,
      _svInMd, _svInInc, _svInAzi, _svQueryMd,
      _hoNote, _hoNext,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  double _d(TextEditingController c, double fb) => double.tryParse(c.text) ?? fb;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;

    final tabs = [
      s.t('🛡️ ورقة القتل', 'Kill Sheet'),
      s.t('🧪 اللطخات والإزاحة', 'Pills & Plug'),
      s.t('⛓️ الاستعصاء', 'Stuck Pipe'),
      s.t('⚖️ الطين والـ Slug', 'Mud & Slug'),
      s.t('🏗️ أسمنت الأغلفة', 'Casing Cement'),
      s.t('📐 المسح TVD', 'Survey TVD'),
      s.t('📋 تسليم الوردية', 'Handover'),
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
        if (_sub == 0) _buildKillSheet(app),
        if (_sub == 1) _buildPlugAndPills(app),
        if (_sub == 2) _buildStuckPipe(app),
        if (_sub == 3) _buildMudSlug(app),
        if (_sub == 4) _buildCasingCement(app),
        if (_sub == 5) _buildSurvey(app),
        if (_sub == 6) _buildHandover(app),
      ],
    );
  }

  Widget _field(String label, TextEditingController ctrl, {double width = 140}) {
    return SizedBox(
      width: width,
      child: TextField(
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label, isDense: true),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  Widget _buildKillSheet(AppState app) {
    final well = app.activeWell;
    final res = DrillingEquations.calculateKillSheet(
      omwPpg: _d(_ksOmw, well.mudWeightPpg),
      lotEmwPpg: _d(_ksLot, 14.5),
      tvdFt: _d(_ksTvd, well.tvdFt),
      shoeTvdFt: _d(_ksShoeTvd, well.casingShoeFt),
      sidppPsi: _d(_ksSidpp, 450),
      sicpPsi: _d(_ksSicp, 620),
      pitGainBbl: _d(_ksGain, 18),
      bhaAnnularCapBblPerFt: well.openHoleAnnCapBblPerFt,
      scrPressurePsi: _d(_ksScrP, 580),
      surfaceToBitStrokes: _d(_ksStrStk, well.surfaceToBitStrokes),
    );
    return SectionCard(
      title: app.s.t('ورقة السيطرة على البئر (Kill Sheet — IWCF / IADC)', 'Well Control Kill Sheet'),
      icon: Icons.shield,
      trailing: OutlinedButton.icon(
        onPressed: () {
          setState(() {
            _ksOmw.text = well.mudWeightPpg.toStringAsFixed(2);
            _ksTvd.text = well.tvdFt.toStringAsFixed(0);
            _ksShoeTvd.text = well.casingShoeFt.toStringAsFixed(0);
            _ksStrStk.text = well.surfaceToBitStrokes.toStringAsFixed(0);
          });
        },
        icon: const Icon(Icons.sync, size: 16),
        label: Text(app.s.t('جلب من البئر', 'Pull Well Data')),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Wait & Weight', label: Text('Wait & Weight')),
              ButtonSegment(value: 'Drillers Method', label: Text("Driller's Method")),
            ],
            selected: {_ksMethod},
            onSelectionChanged: (v) => setState(() => _ksMethod = v.first),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _field('OMW (ppg)', _ksOmw),
              _field('LOT (ppg)', _ksLot),
              _field('TVD (ft)', _ksTvd),
              _field('Shoe TVD (ft)', _ksShoeTvd),
              _field('SIDPP (psi)', _ksSidpp),
              _field('SICP (psi)', _ksSicp),
              _field('SCR P (psi)', _ksScrP),
              _field('Pit Gain (bbl)', _ksGain),
              _field('Surf-Bit (stk)', _ksStrStk),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              MetricTile(label: 'Kill MW (KMW)', value: res.killMudWeightPpg.toStringAsFixed(2), unit: 'ppg', accent: NwdColors.red),
              MetricTile(label: 'ICP / FCP', value: '${res.icpPsi.toStringAsFixed(0)} / ${res.fcpPsi.toStringAsFixed(0)}', unit: 'psi', accent: NwdColors.amber),
              MetricTile(label: 'MAASP Init / Final', value: '${res.maaspInitialPsi.toStringAsFixed(0)} / ${res.maaspFinalPsi.toStringAsFixed(0)}', unit: 'psi'),
              MetricTile(label: 'Form. Pressure', value: res.formationPressurePsi.toStringAsFixed(0), unit: 'psi'),
              MetricTile(label: 'Drop / 100 stk', value: res.pressureDropPer100Stk.toStringAsFixed(1), unit: 'psi'),
              MetricTile(label: 'Influx Type / Grad', value: '${res.influxType} (${res.influxGradientPsiPerFt.toStringAsFixed(2)})', unit: 'psi/ft', accent: NwdColors.red),
            ],
          ),
          const SizedBox(height: 14),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columns: const [
                DataColumn(label: Text('%')),
                DataColumn(label: Text('Strokes')),
                DataColumn(label: Text('Drill Pipe Pressure (psi)')),
              ],
              rows: res.schedule
                  .map((r) => DataRow(cells: [
                        DataCell(Text('${r.percent}%')),
                        DataCell(Text(r.strokes.toStringAsFixed(0))),
                        DataCell(Text(r.drillPipePressurePsi.toStringAsFixed(0), style: const TextStyle(color: NwdColors.cyan, fontWeight: FontWeight.bold))),
                      ]))
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlugAndPills(AppState app) {
    final well = app.activeWell;
    final plug = DrillingEquations.calculateBalancedPlug(
      bottomDepthFt: _d(_plBot, well.holeDepthFt),
      plugLengthFt: _d(_plLen, 300),
      holeIdIn: well.holeSizeIn,
      pipeOdIn: well.dpOdIn,
      pipeIdIn: well.dpIdIn,
      excessPercent: _d(_plExc, 25),
      spacerAheadBbl: _d(_plSpc, 20),
    );
    final stages = DrillingEquations.calculatePillSchedule(
      pillVolBbl: _d(_plVol, 35),
      stringVolBbl: well.stringVolumeBbl,
      annularVolBbl: well.annularVolumeBbl,
      pumpOutputBblPerStk: well.pumpOutputBblPerStk,
      spm: well.spm,
      currentStrokes: _d(_plCurStk, 0),
    );
    return Column(
      children: [
        SectionCard(
          title: app.s.t('جدول مراحل إزاحة اللطخات بالأشواط والزمن المتبقي', 'Pill & Sweep Displacement Schedule'),
          icon: Icons.timeline,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(spacing: 10, runSpacing: 10, children: [
                _field('Pill Vol (bbl)', _plVol),
                _field('Current Strokes', _plCurStk),
              ]),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: [
                    DataColumn(label: Text(app.s.t('المرحلة', 'Stage'))),
                    DataColumn(label: Text(app.s.t('عند شوط', 'At Stroke'))),
                    DataColumn(label: Text(app.s.t('الحجم التراكمي', 'Cum bbl'))),
                    DataColumn(label: Text(app.s.t('المتبقي (شوط / دقيقة)', 'Remaining'))),
                  ],
                  rows: stages
                      .map((st) => DataRow(cells: [
                            DataCell(Text(app.isArabic ? st.stageAr : st.stageEn)),
                            DataCell(Text(st.atStroke.toStringAsFixed(0), style: const TextStyle(color: NwdColors.cyan))),
                            DataCell(Text(st.cumVolumeBbl.toStringAsFixed(1))),
                            DataCell(Text(
                              '${st.remainingStrokes.toStringAsFixed(0)} stk / ${st.remainingMinutes.toStringAsFixed(1)} min',
                              style: TextStyle(color: st.remainingStrokes == 0 ? NwdColors.emerald : NwdColors.amber),
                            )),
                          ]))
                      .toList(),
                ),
              ),
            ],
          ),
        ),
        SectionCard(
          title: app.s.t('توازن سدادة الأسمنت (Balanced Cement Plug)', 'Balanced Cement Plug'),
          icon: Icons.science,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(spacing: 10, runSpacing: 10, children: [
                _field('Bottom MD (ft)', _plBot),
                _field('Plug Len (ft)', _plLen),
                _field('Excess (%)', _plExc),
                _field('Spacer Ahead (bbl)', _plSpc),
              ]),
              const SizedBox(height: 14),
              Wrap(spacing: 10, runSpacing: 10, children: [
                MetricTile(label: 'Slurry Vol', value: plug.slurryVolumeBbl.toStringAsFixed(1), unit: 'bbl'),
                MetricTile(label: 'Spacer Behind', value: plug.spacerBehindBbl.toStringAsFixed(1), unit: 'bbl', accent: NwdColors.amber),
                MetricTile(label: 'Displacement', value: plug.displacementVolumeBbl.toStringAsFixed(1), unit: 'bbl', accent: NwdColors.emerald),
                MetricTile(label: 'Top of Plug', value: plug.plugTopMdFt.toStringAsFixed(0), unit: 'ft'),
              ]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStuckPipe(AppState app) {
    final well = app.activeWell;
    final od = _stSyncWellDp ? well.dpOdIn : _d(_stOd, 5.0);
    final id = _stSyncWellDp ? well.dpIdIn : _d(_stId, 4.276);
    final fp = DrillingEquations.freePointDepthFt(
      stretchIn: _d(_stStretch, 14),
      differentialPullKlb: _d(_stPull, 50),
      pipeOdIn: od,
      pipeIdIn: id,
    );
    final mop = DrillingEquations.maxSafeOverpullKlb(
      pipeOdIn: od,
      pipeIdIn: id,
      grade: _stGrade,
      safetyFactorPercent: _d(_stSf, 85),
      currentBuoyedWeightKlb: well.buoyedStringWeightKlb,
    );
    final zone = DrillingEquations.classifyStuckZone(
      freePointFt: fp,
      casingShoeFt: well.casingShoeFt,
      bitDepthFt: well.currentBitDepthFt,
      bhaLengthFt: well.bhaLengthFt,
      isArabic: app.isArabic,
    );

    String diag = 'Differential Sticking (استعصاء تفاضلي)';
    String action = 'طبّق عزماً خفيفاً، اضرب Jar لأسفل، وجهّز لطخة تحرير (Spotting Fluid).';
    if (_stCirc == 'Blocked') {
      diag = 'Pack-Off / Bridge (تجمع فتات أو انهيار)';
      action = 'لا ترفع الضغط بقوة؛ اعمل بضغط منخفض واضرب Jar عكس اتجاه الحركة الأخيرة.';
    } else if (_stMove == 'DownOnly') {
      diag = 'Wellbore Geometry / Key Seat (تضيق هندسي)';
      action = 'لا تشد للأعلى بقوة! انزل واضرب Jar لأسفل مع تدوير بطيء.';
    }

    return SectionCard(
      title: app.s.t('نقطة الاستعصاء وتحديد المنطقة والشد الآمن', 'Stuck Pipe: Free Point, Zone & Overpull'),
      icon: Icons.link_off,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(app.s.t('مزامنة قطر مواسير البئر تلقائياً (${well.dpOdIn}" / ${well.dpIdIn}")', 'Sync with Active Well DP')),
            value: _stSyncWellDp,
            onChanged: (v) => setState(() => _stSyncWellDp = v),
          ),
          Wrap(spacing: 10, runSpacing: 10, children: [
            if (!_stSyncWellDp) ...[
              _field('OD (in)', _stOd),
              _field('ID (in)', _stId),
            ],
            _field('Diff Pull (klb)', _stPull),
            _field('Stretch (in)', _stStretch),
            _field('Safety Factor %', _stSf),
            DropdownButton<String>(
              value: _stGrade,
              items: const ['E-75', 'X-95', 'G-105', 'S-135'].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
              onChanged: (v) => setState(() => _stGrade = v ?? 'G-105'),
            ),
            DropdownButton<String>(
              value: _stCirc,
              items: const ['Free', 'Restricted', 'Blocked'].map((g) => DropdownMenuItem(value: g, child: Text('Circ: $g'))).toList(),
              onChanged: (v) => setState(() => _stCirc = v ?? 'Free'),
            ),
            DropdownButton<String>(
              value: _stMove,
              items: const ['None', 'DownOnly', 'UpOnly'].map((g) => DropdownMenuItem(value: g, child: Text('Move: $g'))).toList(),
              onChanged: (v) => setState(() => _stMove = v ?? 'None'),
            ),
          ]),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, children: [
            MetricTile(label: 'Free Point Depth', value: fp.toStringAsFixed(0), unit: 'ft', accent: NwdColors.amber),
            MetricTile(label: 'Max Safe Overpull', value: mop.toStringAsFixed(1), unit: 'klb', accent: NwdColors.emerald),
          ]),
          const SizedBox(height: 10),
          ListTile(
            tileColor: NwdColors.bg,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            leading: const Icon(Icons.location_searching, color: NwdColors.amber),
            title: Text(zone, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('$diag\n$action'),
          ),
        ],
      ),
    );
  }

  Widget _buildMudSlug(AppState app) {
    final well = app.activeWell;
    final agent = ApiCatalog.weightingAgents.firstWhere((a) => a.id == _mdAgentId, orElse: () => ApiCatalog.weightingAgents.first);
    final sacks100 = DrillingEquations.weightingSacksPer100Bbl(
      initialMwPpg: well.mudWeightPpg,
      targetMwPpg: _d(_mdTarget, 12.0),
      agentSg: agent.sg,
      sackWeightLb: _d(_mdSackWt, 100),
    );
    final totalSacks = sacks100 * (_d(_mdVol, 500) / 100.0);
    final dilVol = DrillingEquations.dilutionVolumeBbl(
      initialVolBbl: _d(_mdVol, 500),
      initialMwPpg: well.mudWeightPpg,
      targetMwPpg: _d(_mdDilTarget, 10.0),
      baseFluidMwPpg: _d(_mdDilBase, 8.33),
    );
    final dryFt = _d(_mdSlugStds, 2) * well.standLengthFt;
    final slug = DrillingEquations.calculateSlug(
      mudWeightPpg: well.mudWeightPpg,
      slugWeightPpg: _d(_mdSlugMw, 13.5),
      dryPipeLengthFt: dryFt,
      pipeCapacityBblPerFt: well.dpCapacityBblPerFt,
    );

    return Column(
      children: [
        SectionCard(
          title: app.s.t('تثقيل الطين (Barite / CaCO3 / Hematite)', 'Mud Weight-Up (3 Agents)'),
          icon: Icons.scale,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                DropdownButton<String>(
                  value: _mdAgentId,
                  items: ApiCatalog.weightingAgents
                      .map((a) => DropdownMenuItem(value: a.id, child: Text(app.isArabic ? a.nameAr : a.nameEn)))
                      .toList(),
                  onChanged: (v) => setState(() => _mdAgentId = v ?? 'barite'),
                ),
                _field('Active Vol (bbl)', _mdVol),
                _field('Target MW (ppg)', _mdTarget),
                _field('Sack Wt (lb)', _mdSackWt),
              ]),
              const SizedBox(height: 12),
              Wrap(spacing: 10, runSpacing: 10, children: [
                MetricTile(label: 'Sacks / 100 bbl', value: sacks100.toStringAsFixed(1), unit: 'sx'),
                MetricTile(label: 'Total Sacks', value: totalSacks.ceil().toString(), unit: 'sx', accent: NwdColors.amber),
              ]),
            ],
          ),
        ),
        SectionCard(
          title: app.s.t('تخفيف وزن الطين (Mud Dilution)', 'Mud Dilution Calculator'),
          icon: Icons.water_drop_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(spacing: 10, runSpacing: 10, children: [
                _field('Lower Target MW', _mdDilTarget),
                _field('Base Fluid MW', _mdDilBase),
              ]),
              const SizedBox(height: 12),
              MetricTile(label: app.s.t('حجم سائل التخفيف المطلوب', 'Required Base Fluid'), value: dilVol.toStringAsFixed(1), unit: 'bbl', accent: NwdColors.cyan),
            ],
          ),
        ),
        SectionCard(
          title: app.s.t('حاسبة الـ Slug للسحب الجاف (Dry-Pipe Slug)', 'Dry-Pipe Tripping Slug'),
          icon: Icons.opacity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(spacing: 10, runSpacing: 10, children: [
                _field('Dry Stands', _mdSlugStds),
                _field('Slug MW (ppg)', _mdSlugMw),
              ]),
              const SizedBox(height: 12),
              Wrap(spacing: 10, runSpacing: 10, children: [
                MetricTile(label: 'Dry Pipe Len', value: dryFt.toStringAsFixed(0), unit: 'ft'),
                MetricTile(label: 'Slug Volume', value: slug.slugVolumeBbl.toStringAsFixed(1), unit: 'bbl', accent: NwdColors.emerald),
                MetricTile(label: 'Expected Pit Gain', value: slug.pitGainBbl.toStringAsFixed(2), unit: 'bbl', accent: NwdColors.amber),
              ]),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCasingCement(AppState app) {
    final well = app.activeWell;
    final cem = DrillingEquations.calculatePrimaryCementing(
      holeIdIn: _d(_cmHole, 12.25),
      casingOdIn: _d(_cmCsgOd, 9.625),
      casingIdIn: _d(_cmCsgId, 8.681),
      casingWeightLbFt: _d(_cmCsgWt, 47.0),
      casingDepthFt: _d(_cmLen, 5200),
      shoeTrackFt: _d(_cmShoeTrack, 80),
      topOfLeadFt: _d(_cmTopLead, 0),
      topOfTailFt: _d(_cmTopTail, 4200),
      excessPercent: _d(_cmExc, 30),
      mudWeightPpg: well.mudWeightPpg,
      leadMwPpg: _d(_cmLeadMw, 12.5),
      tailMwPpg: _d(_cmTailMw, 15.8),
    );
    return SectionCard(
      title: app.s.t('أسمنت الأغلفة الرئيسي (Lead / Tail + Shoe Track + فحص الطفو)', 'Primary Casing Cementing & Buoyancy Check'),
      icon: Icons.foundation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(spacing: 10, runSpacing: 10, children: [
            _field('Hole ID (in)', _cmHole),
            _field('Csg OD (in)', _cmCsgOd),
            _field('Csg ID (in)', _cmCsgId),
            _field('Csg Wt (lb/ft)', _cmCsgWt),
            _field('Csg Depth (ft)', _cmLen),
            _field('Shoe Track (ft)', _cmShoeTrack),
            _field('Top Lead (ft)', _cmTopLead),
            _field('Top Tail (ft)', _cmTopTail),
            _field('Lead MW (ppg)', _cmLeadMw),
            _field('Tail MW (ppg)', _cmTailMw),
            _field('Excess %', _cmExc),
          ]),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, children: [
            MetricTile(label: 'Lead Vol / Sx', value: '${cem.leadSlurryBbl.toStringAsFixed(1)} / ${cem.leadSacks.toStringAsFixed(0)}', unit: 'bbl/sx'),
            MetricTile(label: 'Tail Vol / Sx', value: '${cem.tailSlurryBbl.toStringAsFixed(1)} / ${cem.tailSacks.toStringAsFixed(0)}', unit: 'bbl/sx', accent: NwdColors.amber),
            MetricTile(label: 'Shoe Track', value: cem.shoeTrackBbl.toStringAsFixed(1), unit: 'bbl'),
            MetricTile(label: 'Displacement', value: cem.displacementBbl.toStringAsFixed(1), unit: 'bbl', accent: NwdColors.emerald),
            MetricTile(label: 'Ext / Int Hydro', value: '${cem.externalHydrostaticPsi.toStringAsFixed(0)} / ${cem.internalHydrostaticPsi.toStringAsFixed(0)}', unit: 'psi'),
            MetricTile(
              label: app.s.t('صافي وزن الغلاف (فحص الطفو)', 'Net Csg HL (Buoyancy)'),
              value: cem.netCasingHookLoadKlb.toStringAsFixed(1),
              unit: 'klb',
              accent: cem.floatRisk ? NwdColors.red : NwdColors.emerald,
            ),
          ]),
          if (cem.floatRisk)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                app.s.t('⚠️ تحذير: خطر طفو الغلاف أثناء الضخ (Casing Float-Out Risk)! يجب تثبيت الغلاف بالسطح.',
                    '⚠️ WARNING: Casing Float-Out Risk! Tie down casing before bumping plug.'),
                style: const TextStyle(color: NwdColors.red, fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSurvey(AppState app) {
    final well = app.activeWell;
    final traj = well.cumulativeTrajectory;
    final qMd = _d(_svQueryMd, well.currentBitDepthFt);
    final interp = DrillingEquations.interpolateTrajectoryAtMd(traj, qMd);

    return Column(
      children: [
        SectionCard(
          title: app.s.t('التحويل التلقائي MD ⇄ TVD عبر المسح التراكمي (Minimum Curvature)', 'MD → TVD Trajectory Interpolator'),
          icon: Icons.explore,
          trailing: ElevatedButton.icon(
            onPressed: !app.canEditActiveWellSpecs
                ? null
                : () {
                    final atBit = DrillingEquations.interpolateTrajectoryAtMd(traj, well.currentBitDepthFt);
                    app.updateActiveWell(well.copyWith(tvdFt: atBit.tvd), auditAction: 'SYNC_TVD_FROM_TRAJECTORY');
                  },
            icon: const Icon(Icons.sync, size: 16),
            label: Text(app.s.t('تطبيق TVD على البئر', 'Sync Well TVD')),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(spacing: 10, runSpacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                _field('Test MD (ft)', _svQueryMd),
                MetricTile(label: 'TVD', value: interp.tvd.toStringAsFixed(1), unit: 'ft'),
                MetricTile(label: 'Inc / Azi', value: '${interp.incDeg.toStringAsFixed(1)}° / ${interp.aziDeg.toStringAsFixed(0)}°', unit: ''),
                MetricTile(label: 'Closure', value: interp.closure.toStringAsFixed(1), unit: 'ft', accent: NwdColors.emerald),
              ]),
            ],
          ),
        ),
        SectionCard(
          title: app.s.t('جدول محطات المسح التراكمي (${traj.length} محطات)', 'Cumulative Directional Survey Table'),
          icon: Icons.table_rows,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (app.canEditActiveWellSpecs)
                Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  _field('MD (ft)', _svInMd, width: 110),
                  _field('Inc (°)', _svInInc, width: 95),
                  _field('Azi (°)', _svInAzi, width: 95),
                  ElevatedButton.icon(
                    onPressed: () {
                      final st = SurveyStation(mdFt: _d(_svInMd, 9000), incDeg: _d(_svInInc, 15), aziDeg: _d(_svInAzi, 120));
                      final list = List<SurveyStation>.from(well.surveyStations)..add(st);
                      app.updateActiveWell(well.copyWith(surveyStations: list), auditAction: 'ADD_SURVEY_STATION');
                    },
                    icon: const Icon(Icons.add),
                    label: Text(app.s.t('+ محطة', '+ Station')),
                  ),
                ]),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columns: const [
                    DataColumn(label: Text('MD (ft)')),
                    DataColumn(label: Text('Inc (°)')),
                    DataColumn(label: Text('Azi (°)')),
                    DataColumn(label: Text('TVD (ft)')),
                    DataColumn(label: Text('North')),
                    DataColumn(label: Text('East')),
                    DataColumn(label: Text('DLS °/100ft')),
                  ],
                  rows: traj
                      .map((r) => DataRow(cells: [
                            DataCell(Text(r.md.toStringAsFixed(0))),
                            DataCell(Text(r.incDeg.toStringAsFixed(1))),
                            DataCell(Text(r.aziDeg.toStringAsFixed(0))),
                            DataCell(Text(r.tvd.toStringAsFixed(1), style: const TextStyle(color: NwdColors.cyan, fontWeight: FontWeight.bold))),
                            DataCell(Text(r.north.toStringAsFixed(1))),
                            DataCell(Text(r.east.toStringAsFixed(1))),
                            DataCell(Text(r.dlsDegPer100Ft.toStringAsFixed(2), style: TextStyle(color: r.dlsDegPer100Ft > 4 ? NwdColors.red : NwdColors.emerald))),
                          ]))
                      .toList(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHandover(AppState app) {
    final text = ExportService.buildWhatsAppHandover(
      app.activeRig,
      app.activeWell,
      extraNote: _hoNote.text,
      nextPlan: _hoNext.text,
    );
    return SectionCard(
      title: app.s.t('ملخص تسليم الوردية والمشاركة الفورية (WhatsApp / PDF)', 'Shift Handover Builder'),
      icon: Icons.assignment_turned_in,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _hoNote,
            maxLines: 2,
            decoration: InputDecoration(labelText: app.s.t('ملاحظات الوردية الحالية', 'Current Shift Notes')),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _hoNext,
            maxLines: 2,
            decoration: InputDecoration(labelText: app.s.t('خطة الوردية القادمة', 'Next Shift Plan')),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: NwdColors.bg, borderRadius: BorderRadius.circular(10)),
            child: SelectableText(text, style: const TextStyle(fontFamily: 'monospace', fontSize: 12)),
          ),
          const SizedBox(height: 10),
          Wrap(spacing: 10, children: [
            ElevatedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: text));
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(app.s.t('تم نسخ ملخص الوردية للواتساب', 'Handover copied for WhatsApp'))),
                  );
                }
              },
              icon: const Icon(Icons.copy),
              label: Text(app.s.t('نسخ للواتساب', 'Copy for WhatsApp')),
            ),
            OutlinedButton.icon(
              onPressed: () => ExportService.printOrShareWellPdf(app.activeRig, app.activeWell),
              icon: const Icon(Icons.picture_as_pdf),
              label: Text(app.s.t('طباعة PDF', 'Print PDF')),
            ),
          ]),
        ],
      ),
    );
  }
}
