import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nwd_drilling_app/core/engineering/drilling_equations.dart';
import 'package:nwd_drilling_app/core/state/app_state.dart';
import 'package:nwd_drilling_app/ui/theme/nwd_theme.dart';

/// Tab 11: Advanced Drilling Engineering Suite (7 Sub-Calculators)
class EngineeringSuiteScreen extends StatefulWidget {
  const EngineeringSuiteScreen({super.key});

  @override
  State<EngineeringSuiteScreen> createState() => _EngineeringSuiteScreenState();
}

class _EngineeringSuiteScreenState extends State<EngineeringSuiteScreen> {
  int _sub = 0;

  // 1. Kill Sheet controllers
  final _ksOmw = TextEditingController(text: '10.8');
  final _ksLot = TextEditingController(text: '14.5');
  final _ksTvd = TextEditingController(text: '8350');
  final _ksShoeTvd = TextEditingController(text: '5200');
  final _ksSidpp = TextEditingController(text: '450');
  final _ksSicp = TextEditingController(text: '620');
  final _ksScrP = TextEditingController(text: '580');
  final _ksStrStk = TextEditingController(text: '1450');

  // 2. Balanced Plug controllers
  final _plBot = TextEditingController(text: '8420');
  final _plLen = TextEditingController(text: '300');
  final _plExc = TextEditingController(text: '25');
  final _plSpc = TextEditingController(text: '20');

  // 3. Stuck Pipe controllers
  final _stPull = TextEditingController(text: '50');
  final _stStretch = TextEditingController(text: '14');
  final _stSf = TextEditingController(text: '85');
  String _stGrade = 'G-105';
  String _stMove = 'None';
  String _stCirc = 'Free';

  // 4. Mud Weighting & Slug controllers
  final _mdVol = TextEditingController(text: '500');
  final _mdTarget = TextEditingController(text: '12.0');
  final _mdSlugMw = TextEditingController(text: '13.5');
  final _mdDryLen = TextEditingController(text: '200');

  // 5. Casing Cementing controllers
  final _cmHole = TextEditingController(text: '12.25');
  final _cmCsgOd = TextEditingController(text: '9.625');
  final _cmCsgId = TextEditingController(text: '8.681');
  final _cmLen = TextEditingController(text: '5200');
  final _cmExc = TextEditingController(text: '30');

  // 6. Directional Survey controllers
  final _svMd1 = TextEditingController(text: '5000');
  final _svInc1 = TextEditingController(text: '5');
  final _svAzi1 = TextEditingController(text: '120');
  final _svMd2 = TextEditingController(text: '5095');
  final _svInc2 = TextEditingController(text: '8');
  final _svAzi2 = TextEditingController(text: '124');

  @override
  void dispose() {
    for (final c in [
      _ksOmw, _ksLot, _ksTvd, _ksShoeTvd, _ksSidpp, _ksSicp, _ksScrP, _ksStrStk,
      _plBot, _plLen, _plExc, _plSpc,
      _stPull, _stStretch, _stSf,
      _mdVol, _mdTarget, _mdSlugMw, _mdDryLen,
      _cmHole, _cmCsgOd, _cmCsgId, _cmLen, _cmExc,
      _svMd1, _svInc1, _svAzi1, _svMd2, _svInc2, _svAzi2,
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
      s.t('🧪 اللطخات والأسمنت', 'Pills & Plug'),
      s.t('⛓️ الاستعصاء', 'Stuck Pipe'),
      s.t('⚖️ الطين والـ Slug', 'Mud & Slug'),
      s.t('🏗️ أسمنت الأغلفة', 'Casing Cement'),
      s.t('📐 المسح TVD', 'Survey TVD'),
    ];

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(tabs.length, (i) {
            return ChoiceChip(
              label: Text(tabs[i]),
              selected: _sub == i,
              onSelected: (_) => setState(() => _sub = i),
            );
          }),
        ),
        const SizedBox(height: 14),
        if (_sub == 0) _buildKillSheet(app),
        if (_sub == 1) _buildPlug(app),
        if (_sub == 2) _buildStuckPipe(app),
        if (_sub == 3) _buildMudSlug(app),
        if (_sub == 4) _buildCasingCement(app),
        if (_sub == 5) _buildSurvey(app),
      ],
    );
  }

  Widget _field(String label, TextEditingController ctrl) {
    return SizedBox(
      width: 145,
      child: TextField(
        controller: ctrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label, isDense: true),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  Widget _buildKillSheet(AppState app) {
    final res = DrillingEquations.calculateKillSheet(
      omwPpg: _d(_ksOmw, 10.8),
      lotEmwPpg: _d(_ksLot, 14.5),
      tvdFt: _d(_ksTvd, 8350),
      shoeTvdFt: _d(_ksShoeTvd, 5200),
      sidppPsi: _d(_ksSidpp, 450),
      scrPressurePsi: _d(_ksScrP, 580),
      surfaceToBitStrokes: _d(_ksStrStk, 1450),
    );
    return SectionCard(
      title: app.s.t('ورقة السيطرة على البئر (Kill Sheet — IWCF/IADC)', 'Well Control Kill Sheet'),
      icon: Icons.shield,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
              _field('Surf-Bit (stk)', _ksStrStk),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              MetricTile(label: 'Kill MW (KMW)', value: res.killMudWeightPpg.toStringAsFixed(2), unit: 'ppg', accent: NwdColors.red),
              MetricTile(label: 'ICP', value: res.icpPsi.toStringAsFixed(0), unit: 'psi', accent: NwdColors.amber),
              MetricTile(label: 'FCP', value: res.fcpPsi.toStringAsFixed(0), unit: 'psi', accent: NwdColors.emerald),
              MetricTile(label: 'MAASP', value: res.maaspPsi.toStringAsFixed(0), unit: 'psi'),
              MetricTile(label: 'Form. Pressure', value: res.formationPressurePsi.toStringAsFixed(0), unit: 'psi'),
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

  Widget _buildPlug(AppState app) {
    final well = app.activeWell;
    final res = DrillingEquations.calculateBalancedPlug(
      bottomDepthFt: _d(_plBot, well.holeDepthFt),
      plugLengthFt: _d(_plLen, 300),
      holeIdIn: well.holeSizeIn,
      pipeOdIn: well.dpOdIn,
      pipeIdIn: well.dpIdIn,
      excessPercent: _d(_plExc, 25),
      spacerAheadBbl: _d(_plSpc, 20),
    );
    return SectionCard(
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
            MetricTile(label: 'Slurry Vol', value: res.slurryVolumeBbl.toStringAsFixed(1), unit: 'bbl'),
            MetricTile(label: 'Spacer Behind', value: res.spacerBehindBbl.toStringAsFixed(1), unit: 'bbl', accent: NwdColors.amber),
            MetricTile(label: 'Displacement', value: res.displacementVolumeBbl.toStringAsFixed(1), unit: 'bbl', accent: NwdColors.emerald),
            MetricTile(label: 'Top of Plug', value: res.plugTopMdFt.toStringAsFixed(0), unit: 'ft'),
          ]),
        ],
      ),
    );
  }

  Widget _buildStuckPipe(AppState app) {
    final well = app.activeWell;
    final fp = DrillingEquations.freePointDepthFt(
      stretchIn: _d(_stStretch, 14),
      differentialPullKlb: _d(_stPull, 50),
      pipeOdIn: well.dpOdIn,
      pipeIdIn: well.dpIdIn,
    );
    final mop = DrillingEquations.maxSafeOverpullKlb(
      pipeOdIn: well.dpOdIn,
      pipeIdIn: well.dpIdIn,
      grade: _stGrade,
      safetyFactorPercent: _d(_stSf, 85),
      currentBuoyedWeightKlb: well.buoyedStringWeightKlb,
    );
    String diag = 'Differential Sticking (استعصاء تفاضلي)';
    if (_stCirc == 'Blocked') {
      diag = 'Pack-Off / Bridge (تجمع فتات أو انهيار)';
    } else if (_stMove == 'DownOnly') {
      diag = 'Wellbore Geometry / Key Seat (تضيق أو Key Seat)';
    }

    return SectionCard(
      title: app.s.t('نقطة الاستعصاء والشد الآمن (Free Point & Overpull)', 'Stuck Pipe & Free Point'),
      icon: Icons.link_off,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(spacing: 10, runSpacing: 10, children: [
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
          Chip(avatar: const Icon(Icons.psychology, color: NwdColors.cyan), label: Text('التشخيص المرجح: $diag')),
        ],
      ),
    );
  }

  Widget _buildMudSlug(AppState app) {
    final well = app.activeWell;
    final sacks100 = DrillingEquations.weightingSacksPer100Bbl(
      initialMwPpg: well.mudWeightPpg,
      targetMwPpg: _d(_mdTarget, 12.0),
    );
    final totalSacks = sacks100 * (_d(_mdVol, 500) / 100.0);
    final slug = DrillingEquations.calculateSlug(
      mudWeightPpg: well.mudWeightPpg,
      slugWeightPpg: _d(_mdSlugMw, 13.5),
      dryPipeLengthFt: _d(_mdDryLen, 200),
      pipeCapacityBblPerFt: well.dpCapacityBblPerFt,
    );
    return SectionCard(
      title: app.s.t('تثقيل الطين بالباريت وحساب الـ Slug', 'Mud Weighting & Heavy Slug'),
      icon: Icons.scale,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(spacing: 10, runSpacing: 10, children: [
            _field('Active Vol (bbl)', _mdVol),
            _field('Target MW (ppg)', _mdTarget),
            _field('Slug MW (ppg)', _mdSlugMw),
            _field('Dry Pipe (ft)', _mdDryLen),
          ]),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, children: [
            MetricTile(label: 'Barite / 100 bbl', value: sacks100.toStringAsFixed(1), unit: 'sx'),
            MetricTile(label: 'Total Barite', value: totalSacks.toStringAsFixed(0), unit: 'sx', accent: NwdColors.amber),
            MetricTile(label: 'Slug Volume', value: slug.slugVolumeBbl.toStringAsFixed(1), unit: 'bbl', accent: NwdColors.emerald),
            MetricTile(label: 'Expected Pit Gain', value: slug.pitGainBbl.toStringAsFixed(2), unit: 'bbl'),
          ]),
        ],
      ),
    );
  }

  Widget _buildCasingCement(AppState app) {
    final annCap = DrillingEquations.annularCapacityWithWashout(
      holeIdIn: _d(_cmHole, 12.25),
      pipeOdIn: _d(_cmCsgOd, 9.625),
      washoutPercent: _d(_cmExc, 30),
    );
    final len = _d(_cmLen, 5200);
    final slurryBbl = annCap * len;
    final dispBbl = DrillingEquations.capacityBblPerFt(_d(_cmCsgId, 8.681)) * len;
    final sacks = (slurryBbl * 5.6146) / 1.18; // Class G yield ~1.18 ft3/sx
    return SectionCard(
      title: app.s.t('حسابات أسمنت الأغلفة (Casing Cementing)', 'Casing Cementing'),
      icon: Icons.foundation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(spacing: 10, runSpacing: 10, children: [
            _field('Hole ID (in)', _cmHole),
            _field('Csg OD (in)', _cmCsgOd),
            _field('Csg ID (in)', _cmCsgId),
            _field('Length (ft)', _cmLen),
            _field('Excess %', _cmExc),
          ]),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, children: [
            MetricTile(label: 'Slurry Volume', value: slurryBbl.toStringAsFixed(1), unit: 'bbl'),
            MetricTile(label: 'Est. Class G Sacks', value: sacks.toStringAsFixed(0), unit: 'sx', accent: NwdColors.amber),
            MetricTile(label: 'Displacement', value: dispBbl.toStringAsFixed(1), unit: 'bbl', accent: NwdColors.emerald),
          ]),
        ],
      ),
    );
  }

  Widget _buildSurvey(AppState app) {
    final res = DrillingEquations.minimumCurvature(
      md1: _d(_svMd1, 5000),
      inc1Deg: _d(_svInc1, 5),
      azi1Deg: _d(_svAzi1, 120),
      md2: _d(_svMd2, 5095),
      inc2Deg: _d(_svInc2, 8),
      azi2Deg: _d(_svAzi2, 124),
    );
    return SectionCard(
      title: app.s.t('المسح الاتجاهي — طريقة الانحناء الأدنى (Minimum Curvature)', 'Directional Survey (Minimum Curvature)'),
      icon: Icons.explore,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(spacing: 10, runSpacing: 10, children: [
            _field('MD 1 (ft)', _svMd1),
            _field('Inc 1 (°)', _svInc1),
            _field('Azi 1 (°)', _svAzi1),
            _field('MD 2 (ft)', _svMd2),
            _field('Inc 2 (°)', _svInc2),
            _field('Azi 2 (°)', _svAzi2),
          ]),
          const SizedBox(height: 14),
          Wrap(spacing: 10, runSpacing: 10, children: [
            MetricTile(label: 'ΔTVD', value: res.deltaTvd.toStringAsFixed(2), unit: 'ft'),
            MetricTile(label: 'ΔNorth', value: res.deltaNorth.toStringAsFixed(2), unit: 'ft', accent: NwdColors.emerald),
            MetricTile(label: 'ΔEast', value: res.deltaEast.toStringAsFixed(2), unit: 'ft', accent: NwdColors.emerald),
            MetricTile(label: 'DLS', value: res.dlsDegPer100Ft.toStringAsFixed(2), unit: '°/100ft', accent: NwdColors.amber),
          ]),
        ],
      ),
    );
  }
}
