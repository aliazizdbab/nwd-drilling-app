import 'package:nwd_drilling_app/core/engineering/drilling_equations.dart';
import 'package:nwd_drilling_app/core/models/drilling_models.dart';

enum AuditSeverity { critical, warning, info }

class WellAuditFinding {
  final String code;
  final AuditSeverity severity;
  final String field;
  final String titleAr;
  final String titleEn;
  final String detailsAr;
  final String detailsEn;
  final String suggestionAr;
  final String suggestionEn;
  final Map<String, dynamic>? autoFixParams;

  const WellAuditFinding({
    required this.code,
    required this.severity,
    required this.field,
    required this.titleAr,
    required this.titleEn,
    required this.detailsAr,
    required this.detailsEn,
    required this.suggestionAr,
    required this.suggestionEn,
    this.autoFixParams,
  });

  String title(bool isAr) => isAr ? titleAr : titleEn;
  String details(bool isAr) => isAr ? detailsAr : detailsEn;
  String suggestion(bool isAr) => isAr ? suggestionAr : suggestionEn;

  Map<String, dynamic> toJson() => {
        'code': code,
        'severity': severity.name,
        'field': field,
        'titleAr': titleAr,
        'titleEn': titleEn,
        'detailsAr': detailsAr,
        'detailsEn': detailsEn,
        'suggestionAr': suggestionAr,
        'suggestionEn': suggestionEn,
        if (autoFixParams != null) 'autoFixParams': autoFixParams,
      };
}

/// Automated 16-Rule Drilling Engineering Input Validator & Anomaly Scanner.
/// Used by the Built-in AI Assistant, UI Audit Panel, REST API, CLI, and MCP Agents.
class WellAuditor {
  const WellAuditor._();

  static List<WellAuditFinding> audit(WellModel well) {
    final findings = <WellAuditFinding>[];

    // 1. DP ID >= DP OD
    if (well.dpIdIn >= well.dpOdIn || well.dpIdIn <= 0 || well.dpOdIn <= 0) {
      findings.add(WellAuditFinding(
        code: 'GEO_DP_ID_GT_OD',
        severity: AuditSeverity.critical,
        field: 'dpIdIn/dpOdIn',
        titleAr: 'خطأ هندسي في أقطار مواسير الحفر (DP)',
        titleEn: 'Invalid Drill Pipe Geometry (ID >= OD)',
        detailsAr: 'القطر الداخلي (${well.dpIdIn}") أكبر من أو يساوي الخارجي (${well.dpOdIn}").',
        detailsEn: 'Drill pipe ID (${well.dpIdIn}") is >= OD (${well.dpOdIn}").',
        suggestionAr: 'أعد ضبط أقطار ماسورة 5" القياسية (OD=5.0", ID=4.276").',
        suggestionEn: 'Reset to standard 5" DP (OD=5.0", ID=4.276").',
        autoFixParams: {'dpOdIn': 5.0, 'dpIdIn': 4.276},
      ));
    }

    // 2. Hole Size <= DP OD
    if (well.holeSizeIn <= well.dpOdIn) {
      findings.add(WellAuditFinding(
        code: 'GEO_HOLE_LT_DP',
        severity: AuditSeverity.critical,
        field: 'holeSizeIn',
        titleAr: 'قطر الحفرة أصغر من قطر المواسير!',
        titleEn: 'Hole Size <= Drill Pipe OD',
        detailsAr: 'قطر الحفرة (${well.holeSizeIn}") لا يتسع لمواسير الحفر (${well.dpOdIn}").',
        detailsEn: 'Hole size (${well.holeSizeIn}") cannot accommodate DP OD (${well.dpOdIn}").',
        suggestionAr: 'تحقق من قطر الحفرة المفتوحة وأعد ضبطه (مثل 8.5").',
        suggestionEn: 'Verify open hole diameter (e.g., 8.5").',
      ));
    }

    // 3. Any BHA OD > Hole Size
    for (final c in well.bha) {
      if (c.odIn > well.holeSizeIn + 0.05) {
        findings.add(WellAuditFinding(
          code: 'GEO_BHA_OD_EXCEEDS_HOLE',
          severity: AuditSeverity.critical,
          field: 'bha',
          titleAr: 'مكون BHA أكبر من قطر الحفرة!',
          titleEn: 'BHA Tool OD Exceeds Hole Size',
          detailsAr: 'الأداة "${c.name}" قطرها ${c.odIn}" أكبر من قطر الحفرة ${well.holeSizeIn}".',
          detailsEn: 'Tool "${c.name}" OD (${c.odIn}") exceeds hole size (${well.holeSizeIn}").',
          suggestionAr: 'صحّح قطر الأداة في تبويب BHA أو حدّث قطر الحفرة.',
          suggestionEn: 'Correct BHA tool OD or update open hole size.',
        ));
        break;
      }
    }

    // 4. Hole Size > Casing ID (without under-reamer note)
    if (well.holeSizeIn > well.casingIdIn + 0.05) {
      findings.add(WellAuditFinding(
        code: 'GEO_HOLE_GT_CSG_ID',
        severity: AuditSeverity.warning,
        field: 'holeSizeIn/casingIdIn',
        titleAr: 'قطر الحفرة أكبر من القطر الداخلي للغلاف',
        titleEn: 'Open Hole Larger Than Casing ID',
        detailsAr: 'حجم الحفرة (${well.holeSizeIn}") أكبر من القطر الداخلي للغلاف (${well.casingIdIn}").',
        detailsEn: 'Hole size (${well.holeSizeIn}") > Casing ID (${well.casingIdIn}").',
        suggestionAr: 'تأكد هل تستخدم Under-reamer أم أن القطر الداخلي للغلاف مُدخل خطأً.',
        suggestionEn: 'Confirm under-reamer usage or verify last Casing ID.',
      ));
    }

    // 5. Bit Depth > Hole Depth
    if (well.currentBitDepthFt > well.holeDepthFt + 0.5) {
      findings.add(WellAuditFinding(
        code: 'DEP_BIT_GT_HOLE',
        severity: AuditSeverity.critical,
        field: 'currentBitDepthFt',
        titleAr: 'عمق الدقاق يتجاوز عمق الحفرة الكلي!',
        titleEn: 'Bit Depth Exceeds Hole Depth',
        detailsAr: 'عمق الدقاق (${well.currentBitDepthFt.toStringAsFixed(1)} ft) > عمق الحفرة (${well.holeDepthFt.toStringAsFixed(1)} ft).',
        detailsEn: 'Bit depth (${well.currentBitDepthFt.toStringAsFixed(1)} ft) > Hole depth (${well.holeDepthFt.toStringAsFixed(1)} ft).',
        suggestionAr: 'زامن عمق الحفرة ليساوي عمق الدقاق الحالي.',
        suggestionEn: 'Sync hole depth to match current bit depth.',
        autoFixParams: {'holeDepthFt': well.currentBitDepthFt},
      ));
    }

    // 6. TVD > Hole MD (Physically impossible)
    if (well.tvdFt > well.holeDepthFt + 1.0) {
      findings.add(WellAuditFinding(
        code: 'DEP_TVD_GT_MD',
        severity: AuditSeverity.critical,
        field: 'tvdFt',
        titleAr: 'العمق الرأسي TVD أكبر من العمق المقاس MD (مستحيل فيزيائياً)',
        titleEn: 'TVD Exceeds Measured Depth (Physically Impossible)',
        detailsAr: 'TVD (${well.tvdFt.toStringAsFixed(1)} ft) > MD (${well.holeDepthFt.toStringAsFixed(1)} ft)، مما يسبب خطأ في الضغط الهيدروستاتيكي وورقة القتل.',
        detailsEn: 'TVD (${well.tvdFt.toStringAsFixed(1)} ft) > MD (${well.holeDepthFt.toStringAsFixed(1)} ft), invalidating hydrostatic & kill sheet calculations.',
        suggestionAr: 'صحّح TVD ليساوي أو يقل عن العمق المقاس (MD).',
        suggestionEn: 'Clamp TVD to <= MD (or sync from Directional Survey).',
        autoFixParams: {'tvdFt': well.holeDepthFt},
      ));
    }

    // 7. Casing Shoe > Hole Depth
    if (well.casingShoeFt > well.holeDepthFt + 1.0) {
      findings.add(WellAuditFinding(
        code: 'DEP_SHOE_GT_HOLE',
        severity: AuditSeverity.warning,
        field: 'casingShoeFt',
        titleAr: 'حذاء الغلاف أعمق من عمق الحفرة الحالي',
        titleEn: 'Casing Shoe Deeper Than Current Hole Depth',
        detailsAr: 'Casing Shoe (${well.casingShoeFt.toStringAsFixed(0)} ft) > Hole Depth (${well.holeDepthFt.toStringAsFixed(0)} ft).',
        detailsEn: 'Casing Shoe (${well.casingShoeFt.toStringAsFixed(0)} ft) > Hole Depth (${well.holeDepthFt.toStringAsFixed(0)} ft).',
        suggestionAr: 'راجع عمق حذاء الغلاف أو عمق الحفرة.',
        suggestionEn: 'Verify Casing Shoe depth or current Hole Depth.',
      ));
    }

    // 8. Mud Weight out of realistic bounds
    if (well.mudWeightPpg < 8.33 || well.mudWeightPpg > 22.0) {
      findings.add(WellAuditFinding(
        code: 'MUD_WEIGHT_RANGE',
        severity: AuditSeverity.critical,
        field: 'mudWeightPpg',
        titleAr: 'وزن الطين خارج النطاق الواقعي',
        titleEn: 'Mud Weight Outside Realistic Range',
        detailsAr: 'وزن الطين المدخل (${well.mudWeightPpg} ppg) غير اعتيادي (النطاق الطبيعي 8.33–20 ppg).',
        detailsEn: 'Entered mud weight (${well.mudWeightPpg} ppg) is outside normal range (8.33–20 ppg).',
        suggestionAr: 'تحقق هل تم إدخال القيمة بوحدة SG بدلاً من ppg!',
        suggestionEn: 'Verify whether SG was accidentally entered instead of ppg!',
      ));
    }

    // 9. Empty/Invalid Bit Nozzles
    if (well.tfaSqIn <= 0.001) {
      findings.add(WellAuditFinding(
        code: 'HYD_NOZZLES_EMPTY',
        severity: AuditSeverity.critical,
        field: 'bitNozzles32',
        titleAr: 'فوهات الدقاق فارغة أو صفرية (TFA = 0)',
        titleEn: 'Missing or Zero Bit Nozzles (TFA = 0)',
        detailsAr: 'لا يمكن حساب فقدان ضغط الدقاق أو الـ HHP/HSI بدون فوهات صالحة.',
        detailsEn: 'Cannot compute bit pressure drop, HHP, or HSI with zero TFA.',
        suggestionAr: 'ضبط فوهات افتراضية 3 × 13/32".',
        suggestionEn: 'Set default 3 × 13/32" nozzles.',
        autoFixParams: {'bitNozzles32': [13.0, 13.0, 13.0]},
      ));
    }

    // 10 & 11. Annular Velocity (AV) Low / High
    final av = well.annularVelocityFtMin;
    final optSpm = well.flowAdvisor.spmOptimal.roundToDouble();
    if (well.spm > 0 && av < well.alertLimits.minAvFtMin) {
      findings.add(WellAuditFinding(
        code: 'HYD_AV_LOW',
        severity: AuditSeverity.warning,
        field: 'spm',
        titleAr: 'انخفاض السرعة الحلقية AV — خطر ضعف تنظيف البئر',
        titleEn: 'Low Annular Velocity — Hole Cleaning Risk',
        detailsAr: 'السرعة الحلقية الحالية (${av.toStringAsFixed(0)} ft/min) أقل من الحد الأدنى (${well.alertLimits.minAvFtMin.toInt()} ft/min).',
        detailsEn: 'Current AV (${av.toStringAsFixed(0)} ft/min) is below minimum (${well.alertLimits.minAvFtMin.toInt()} ft/min).',
        suggestionAr: 'ارفع سرعة المضخة إلى السرعة المثلى (${optSpm.toInt()} SPM).',
        suggestionEn: 'Increase pump speed to optimal (${optSpm.toInt()} SPM).',
        autoFixParams: {'spm': optSpm},
      ));
    } else if (well.spm > 0 && av > well.alertLimits.maxAvFtMin) {
      findings.add(WellAuditFinding(
        code: 'HYD_AV_HIGH',
        severity: AuditSeverity.warning,
        field: 'spm',
        titleAr: 'ارتفاع السرعة الحلقية AV — خطر تآكل الجدران (Washout)',
        titleEn: 'Excessive Annular Velocity — Washout Risk',
        detailsAr: 'السرعة الحلقية (${av.toStringAsFixed(0)} ft/min) تتجاوز الحد الأقصى (${well.alertLimits.maxAvFtMin.toInt()} ft/min).',
        detailsEn: 'Current AV (${av.toStringAsFixed(0)} ft/min) exceeds max (${well.alertLimits.maxAvFtMin.toInt()} ft/min).',
        suggestionAr: 'خفّض سرعة المضخة إلى السرعة المثلى (${optSpm.toInt()} SPM).',
        suggestionEn: 'Reduce pump speed to optimal (${optSpm.toInt()} SPM).',
        autoFixParams: {'spm': optSpm},
      ));
    }

    // 12. Pump SPM > Max
    if (well.spm > well.alertLimits.maxPumpSpm) {
      findings.add(WellAuditFinding(
        code: 'HYD_SPM_OVER_MAX',
        severity: AuditSeverity.warning,
        field: 'spm',
        titleAr: 'تجاوز الحد الأقصى لسرعة المضخة (SPM)',
        titleEn: 'Pump SPM Exceeds Safety Limit',
        detailsAr: 'السرعة الحالية (${well.spm.toStringAsFixed(0)} SPM) > الحد (${well.alertLimits.maxPumpSpm.toInt()} SPM).',
        detailsEn: 'Current SPM (${well.spm.toStringAsFixed(0)}) > Max (${well.alertLimits.maxPumpSpm.toInt()}).',
        suggestionAr: 'خفّض SPM لتكون ضمن الحد الأقصى.',
        suggestionEn: 'Lower SPM within pump max limit.',
        autoFixParams: {'spm': well.alertLimits.maxPumpSpm},
      ));
    }

    // 13. Insufficient BHA Weight for Target WOB
    final reqBha = DrillingEquations.requiredBhaAirWeightKlb(
      targetWobKlb: well.targetWobKlb,
      mudWeightPpg: well.mudWeightPpg,
      neutralPointPercent: 80.0,
    );
    if (well.bha.isNotEmpty && well.bhaAirWeightKlb < reqBha) {
      findings.add(WellAuditFinding(
        code: 'BHA_INSUFFICIENT_WOB',
        severity: AuditSeverity.warning,
        field: 'bha/targetWobKlb',
        titleAr: 'وزن الـ BHA غير كافٍ للـ WOB المستهدف (خطر ضغط مواسير DP)',
        titleEn: 'Insufficient BHA Weight for Target WOB',
        detailsAr: 'وزن BHA الفعلي (${well.bhaAirWeightKlb.toStringAsFixed(1)} klb) أقل من المطلوب (${reqBha.toStringAsFixed(1)} klb) للحفاظ على نقطة التعادل عند 80%.',
        detailsEn: 'Actual BHA air weight (${well.bhaAirWeightKlb.toStringAsFixed(1)} klb) < required (${reqBha.toStringAsFixed(1)} klb) for 80% neutral point.',
        suggestionAr: 'أضف HWDP/Drill Collars أو خفّض WOB المستهدف.',
        suggestionEn: 'Add HWDP/DC joints or lower target WOB.',
      ));
    }

    // 14. Pit Gain / Loss Alarm
    if (well.pitDiffBbl.abs() >= well.alertLimits.maxPitGainBbl) {
      findings.add(WellAuditFinding(
        code: 'WC_PIT_GAIN_ALARM',
        severity: AuditSeverity.critical,
        field: 'actualPitVolBbl',
        titleAr: 'إنذار سيطرة على البئر: تغير غير طبيعي في الأحواض!',
        titleEn: 'Well Control Alert: Abnormal Pit Gain/Loss!',
        detailsAr: 'التغير في حجم الأحواض (${well.pitDiffBbl >= 0 ? "+" : ""}${well.pitDiffBbl.toStringAsFixed(1)} bbl) تجاوز حد الأمان (${well.alertLimits.maxPitGainBbl} bbl).',
        detailsEn: 'Pit volume delta (${well.pitDiffBbl.toStringAsFixed(1)} bbl) exceeded safety threshold (${well.alertLimits.maxPitGainBbl} bbl).',
        suggestionAr: 'نفّذ فحص تدفق (Flow Check) فوري واستعد لورقة القتل (Kill Sheet).',
        suggestionEn: 'Perform immediate Flow Check and prepare Kill Sheet.',
      ));
    }

    // 15. Trip Sheet Discrepancy
    if (well.tripSheet.isNotEmpty && well.tripSheet.last.diffBbl.abs() >= well.alertLimits.tripToleranceBbl) {
      final last = well.tripSheet.last;
      findings.add(WellAuditFinding(
        code: 'WC_TRIP_DISCREPANCY',
        severity: AuditSeverity.critical,
        field: 'tripSheet',
        titleAr: 'انحراف خطير في تعبئة البئر (Trip Tank Discrepancy)',
        titleEn: 'Critical Trip Tank Discrepancy',
        detailsAr: 'عند الستاند #${last.standNo} بلغ الانحراف ${last.diffBbl.toStringAsFixed(2)} bbl (الحد ${well.alertLimits.tripToleranceBbl} bbl).',
        detailsEn: 'At Stand #${last.standNo}, trip tank discrepancy is ${last.diffBbl.toStringAsFixed(2)} bbl.',
        suggestionAr: 'أوقف السحب/النزول فوراً ونفّذ Flow Check.',
        suggestionEn: 'Stop tripping immediately and perform a Flow Check.',
      ));
    }

    // 16. Directional Survey High DLS
    final traj = well.cumulativeTrajectory;
    for (final row in traj) {
      if (row.dlsDegPer100Ft > 4.0) {
        findings.add(WellAuditFinding(
          code: 'SURV_HIGH_DLS',
          severity: AuditSeverity.warning,
          field: 'surveyStations',
          titleAr: 'شدة انحناء مرتفعة (High DLS > 4°/100ft)',
          titleEn: 'High Dogleg Severity (DLS > 4°/100ft)',
          detailsAr: 'تم رصد DLS = ${row.dlsDegPer100Ft.toStringAsFixed(2)}°/100ft عند عمق ${row.md.toStringAsFixed(0)} ft (خطر Key Seat وإجهاد المواسير).',
          detailsEn: 'Detected DLS of ${row.dlsDegPer100Ft.toStringAsFixed(2)}°/100ft at MD ${row.md.toStringAsFixed(0)} ft.',
          suggestionAr: 'راقب عزم الدوران والسحب الإضافي (Overpull) عند عبور هذا العمق.',
          suggestionEn: 'Monitor torque & drag closely when tripping through this interval.',
        ));
        break;
      }
    }

    return findings;
  }
}
