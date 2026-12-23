import 'dart:math' as math;

class KillSheetScheduleRow {
  final int percent;
  final double strokes;
  final double drillPipePressurePsi;

  const KillSheetScheduleRow({
    required this.percent,
    required this.strokes,
    required this.drillPipePressurePsi,
  });
}

class KillSheetResult {
  final double formationPressurePsi;
  final double killMudWeightPpg;
  final double icpPsi;
  final double fcpPsi;
  final double maaspInitialPsi;
  final double maaspFinalPsi;
  final double pressureDropPer100Stk;
  final double influxHeightFt;
  final double influxGradientPsiPerFt;
  final String influxType;
  final List<KillSheetScheduleRow> schedule;

  const KillSheetResult({
    required this.formationPressurePsi,
    required this.killMudWeightPpg,
    required this.icpPsi,
    required this.fcpPsi,
    required this.maaspInitialPsi,
    required this.maaspFinalPsi,
    required this.pressureDropPer100Stk,
    required this.influxHeightFt,
    required this.influxGradientPsiPerFt,
    required this.influxType,
    required this.schedule,
  });

  double get maaspPsi => maaspInitialPsi;
}

class SlugResult {
  final double hydrostaticDropPsi;
  final double slugLengthFt;
  final double slugVolumeBbl;
  final double pitGainBbl;

  const SlugResult({
    required this.hydrostaticDropPsi,
    required this.slugLengthFt,
    required this.slugVolumeBbl,
    required this.pitGainBbl,
  });
}

class BalancedPlugResult {
  final double slurryVolumeBbl;
  final double spacerBehindBbl;
  final double displacementVolumeBbl;
  final double plugTopMdFt;

  const BalancedPlugResult({
    required this.slurryVolumeBbl,
    required this.spacerBehindBbl,
    required this.displacementVolumeBbl,
    required this.plugTopMdFt,
  });
}

class PillDisplacementStage {
  final String stageAr;
  final String stageEn;
  final double atStroke;
  final double cumVolumeBbl;
  final double remainingStrokes;
  final double remainingMinutes;

  const PillDisplacementStage({
    required this.stageAr,
    required this.stageEn,
    required this.atStroke,
    required this.cumVolumeBbl,
    required this.remainingStrokes,
    required this.remainingMinutes,
  });
}

class PrimaryCementingResult {
  final double leadSlurryBbl;
  final double tailSlurryBbl;
  final double shoeTrackBbl;
  final double totalSlurryBbl;
  final double leadSacks;
  final double tailSacks;
  final double displacementBbl;
  final double externalHydrostaticPsi;
  final double internalHydrostaticPsi;
  final double netCasingHookLoadKlb;
  final bool floatRisk;

  const PrimaryCementingResult({
    required this.leadSlurryBbl,
    required this.tailSlurryBbl,
    required this.shoeTrackBbl,
    required this.totalSlurryBbl,
    required this.leadSacks,
    required this.tailSacks,
    required this.displacementBbl,
    required this.externalHydrostaticPsi,
    required this.internalHydrostaticPsi,
    required this.netCasingHookLoadKlb,
    required this.floatRisk,
  });
}

class FlowAdvisorResult {
  final double qMinGpm;
  final double qOptimalGpm;
  final double qMaxGpm;
  final double spmMin;
  final double spmOptimal;
  final double spmMax;
  final double avDpFtMin;
  final double avBhaFtMin;
  final double avCsgFtMin;

  const FlowAdvisorResult({
    required this.qMinGpm,
    required this.qOptimalGpm,
    required this.qMaxGpm,
    required this.spmMin,
    required this.spmOptimal,
    required this.spmMax,
    required this.avDpFtMin,
    required this.avBhaFtMin,
    required this.avCsgFtMin,
  });
}

class SppBreakdownResult {
  final double surfaceLossPsi;
  final double stringLossPsi;
  final double motorLossPsi;
  final double bitLossPsi;
  final double annularLossPsi;
  final double totalSppPsi;

  const SppBreakdownResult({
    required this.surfaceLossPsi,
    required this.stringLossPsi,
    required this.motorLossPsi,
    required this.bitLossPsi,
    required this.annularLossPsi,
    required this.totalSppPsi,
  });
}

class SurveyStationResult {
  final double deltaMd;
  final double deltaTvd;
  final double deltaNorth;
  final double deltaEast;
  final double doglegDeg;
  final double dlsDegPer100Ft;

  const SurveyStationResult({
    required this.deltaMd,
    required this.deltaTvd,
    required this.deltaNorth,
    required this.deltaEast,
    required this.doglegDeg,
    required this.dlsDegPer100Ft,
  });
}

class CumulativeSurveyRow {
  final double md;
  final double incDeg;
  final double aziDeg;
  final double tvd;
  final double north;
  final double east;
  final double closure;
  final double dlsDegPer100Ft;

  const CumulativeSurveyRow({
    required this.md,
    required this.incDeg,
    required this.aziDeg,
    required this.tvd,
    required this.north,
    required this.east,
    required this.closure,
    required this.dlsDegPer100Ft,
  });
}

/// Verified API / IADC / IFP Drilling Engineering Equations Engine (v2.0).
/// All internal calculations use Oilfield API units (ft, in, bbl, ppg, psi, gpm, klb).
class DrillingEquations {
  const DrillingEquations._();

  // =========================================================================
  // 1. CAPACITIES & DISPLACEMENTS (Volume & Diameter Washout Modes)
  // =========================================================================

  static double capacityBblPerFt(double idIn) {
    if (idIn <= 0) return 0.0;
    return (idIn * idIn) / 1029.4;
  }

  static double annularCapacityBblPerFt(double holeIdIn, double pipeOdIn) {
    if (holeIdIn <= 0 || pipeOdIn < 0 || holeIdIn <= pipeOdIn) return 0.0;
    return ((holeIdIn * holeIdIn) - (pipeOdIn * pipeOdIn)) / 1029.4;
  }

  /// Open-hole annular capacity supporting both 'vol' (+% volume) and 'dia' (+% effective diameter).
  static double annularCapacityWithWashout({
    required double holeIdIn,
    required double pipeOdIn,
    double washoutPercent = 0.0,
    String washoutMode = 'vol',
  }) {
    final pct = washoutPercent.clamp(0.0, 200.0);
    if (washoutMode == 'dia') {
      final effHole = holeIdIn * (1.0 + pct / 100.0);
      return annularCapacityBblPerFt(effHole, pipeOdIn);
    }
    final base = annularCapacityBblPerFt(holeIdIn, pipeOdIn);
    return base * (1.0 + pct / 100.0);
  }

  static double closedEndDisplacementBblPerFt(double odIn) {
    if (odIn <= 0) return 0.0;
    return (odIn * odIn) / 1029.4;
  }

  static double openEndDisplacementBblPerFt(double odIn, double idIn) {
    if (odIn <= 0 || idIn < 0 || odIn <= idIn) return 0.0;
    return ((odIn * odIn) - (idIn * idIn)) / 1029.4;
  }

  static double steelDisplacementFromWeightBblPerFt(double weightLbPerFt) {
    if (weightLbPerFt <= 0) return 0.0;
    return weightLbPerFt / 2747.0;
  }

  // =========================================================================
  // 2. HYDROSTATICS, BUOYANCY, BHA & IFP DRILL STEM DESIGN (B52–B60)
  // =========================================================================

  /// Unified Buoyancy Factor (steel density = 65.44 ppg).
  static double buoyancyFactor(double mudWeightPpg) {
    if (mudWeightPpg <= 0) return 1.0;
    return (1.0 - (mudWeightPpg / 65.44)).clamp(0.0, 1.0);
  }

  static double hydrostaticPressurePsi(double mudWeightPpg, double tvdFt) {
    if (mudWeightPpg <= 0 || tvdFt <= 0) return 0.0;
    return 0.052 * mudWeightPpg * tvdFt;
  }

  static double pressureGradientPsiPerFt(double mudWeightPpg) {
    if (mudWeightPpg <= 0) return 0.0;
    return 0.052 * mudWeightPpg;
  }

  static double equivalentMudWeightPpg(double pressurePsi, double tvdFt) {
    if (tvdFt <= 0 || pressurePsi <= 0) return 0.0;
    return pressurePsi / (0.052 * tvdFt);
  }

  static double ecdPpg({
    required double mudWeightPpg,
    required double annularPressureLossPsi,
    required double tvdFt,
  }) {
    if (tvdFt <= 0) return mudWeightPpg;
    return mudWeightPpg + (annularPressureLossPsi / (0.052 * tvdFt));
  }

  static double requiredBhaAirWeightKlb({
    required double targetWobKlb,
    required double mudWeightPpg,
    double inclinationDeg = 0.0,
    double neutralPointPercent = 80.0,
  }) {
    final bf = buoyancyFactor(mudWeightPpg);
    final cosInc = math.cos(inclinationDeg.clamp(0.0, 85.0) * math.pi / 180.0);
    final fpn = (neutralPointPercent.clamp(10.0, 100.0)) / 100.0;
    final denom = bf * cosInc * fpn;
    if (denom <= 0 || targetWobKlb <= 0) return 0.0;
    return targetWobKlb / denom;
  }

  /// IFP B55: Maximum Allowable Torque under combined tensile load (ft-lb).
  static double maxAllowableTorqueFtLb({
    required double actualTensionKlb,
    required double yieldTensionKlb,
    required double pureMakeUpTorqueFtLb,
  }) {
    if (yieldTensionKlb <= 0 || pureMakeUpTorqueFtLb <= 0) return 0.0;
    final ratio = (actualTensionKlb / yieldTensionKlb).clamp(0.0, 1.0);
    if (ratio >= 1.0) return 0.0;
    return pureMakeUpTorqueFtLb * math.sqrt(1.0 - ratio * ratio);
  }

  /// IFP B58 (Dawson-Paslay): Critical Sinusoidal Buckling Force (klb) in inclined wellbores.
  static double criticalBucklingForceKlb({
    required double pipeOdIn,
    required double pipeIdIn,
    required double holeIdIn,
    required double buoyedWeightLbFt,
    required double inclinationDeg,
  }) {
    final radClearIn = (holeIdIn - pipeOdIn) / 2.0;
    if (radClearIn <= 0 || buoyedWeightLbFt <= 0 || pipeOdIn <= pipeIdIn) return 0.0;
    const ePsi = 30e6;
    final inertiaIn4 = (math.pi / 64.0) * (math.pow(pipeOdIn, 4) - math.pow(pipeIdIn, 4));
    final sinInc = math.sin(inclinationDeg.clamp(0.5, 90.0) * math.pi / 180.0);
    // F_cr (lbf) = 2 * sqrt(E * I * w_b * sin(inc) / (12 * r))
    final fCrLbf = 2.0 * math.sqrt((ePsi * inertiaIn4 * buoyedWeightLbFt * sinInc) / (12.0 * radClearIn));
    return fCrLbf / 1000.0;
  }

  // =========================================================================
  // 3. PUMP OUTPUT, HYDRAULICS, SMART FLOW ADVISOR & SPP BREAKDOWN
  // =========================================================================

  static double triplexPumpOutputBblPerStk({
    required double linerIdIn,
    required double strokeLengthIn,
    double efficiencyPercent = 95.0,
  }) {
    if (linerIdIn <= 0 || strokeLengthIn <= 0 || efficiencyPercent <= 0) return 0.0;
    return 0.000243 * linerIdIn * linerIdIn * strokeLengthIn * (efficiencyPercent / 100.0);
  }

  static double duplexPumpOutputBblPerStk({
    required double linerIdIn,
    required double rodOdIn,
    required double strokeLengthIn,
    double efficiencyPercent = 90.0,
  }) {
    if (linerIdIn <= 0 || strokeLengthIn <= 0 || efficiencyPercent <= 0) return 0.0;
    final term = (2.0 * linerIdIn * linerIdIn) - (rodOdIn * rodOdIn);
    if (term <= 0) return 0.0;
    return 0.000162 * strokeLengthIn * term * (efficiencyPercent / 100.0);
  }

  static double flowRateGpm({required double pumpOutputBblPerStk, required double spm}) {
    if (pumpOutputBblPerStk <= 0 || spm <= 0) return 0.0;
    return pumpOutputBblPerStk * spm * 42.0;
  }

  static double annularVelocityFtPerMin({
    required double flowRateGpm,
    required double holeIdIn,
    required double pipeOdIn,
  }) {
    final denom = (holeIdIn * holeIdIn) - (pipeOdIn * pipeOdIn);
    if (flowRateGpm <= 0 || denom <= 0) return 0.0;
    return (24.5 * flowRateGpm) / denom;
  }

  static double totalFlowAreaSqIn(List<double> nozzleSizes32nd) {
    double sumSq = 0.0;
    for (final n in nozzleSizes32nd) {
      if (n > 0) sumSq += n * n;
    }
    return sumSq / 1303.8;
  }

  static double bitPressureDropPsi({
    required double flowRateGpm,
    required double mudWeightPpg,
    required double tfaSqIn,
    double dischargeCoeff = 0.95,
  }) {
    if (flowRateGpm <= 0 || mudWeightPpg <= 0 || tfaSqIn <= 0) return 0.0;
    final denom = 12031.0 * dischargeCoeff * dischargeCoeff * tfaSqIn * tfaSqIn;
    return (mudWeightPpg * flowRateGpm * flowRateGpm) / denom;
  }

  static double bitHydraulicHorsepower({required double bitPressureDropPsi, required double flowRateGpm}) {
    if (bitPressureDropPsi <= 0 || flowRateGpm <= 0) return 0.0;
    return (bitPressureDropPsi * flowRateGpm) / 1714.0;
  }

  static double hsi({required double bitHhp, required double bitSizeIn}) {
    if (bitHhp <= 0 || bitSizeIn <= 0) return 0.0;
    return bitHhp / (0.785398 * bitSizeIn * bitSizeIn);
  }

  static double nozzleVelocityFtPerSec({required double flowRateGpm, required double tfaSqIn}) {
    if (flowRateGpm <= 0 || tfaSqIn <= 0) return 0.0;
    return (0.32086 * flowRateGpm) / tfaSqIn;
  }

  static double jetImpactForceLbf({
    required double flowRateGpm,
    required double mudWeightPpg,
    required double bitPressureDropPsi,
  }) {
    if (flowRateGpm <= 0 || mudWeightPpg <= 0 || bitPressureDropPsi <= 0) return 0.0;
    return 0.0173 * flowRateGpm * math.sqrt(mudWeightPpg * bitPressureDropPsi);
  }

  static double binghamAnnularPressureLossPsi({
    required double pvCp,
    required double ypLbf100SqFt,
    required double avFtMin,
    required double holeIdIn,
    required double pipeOdIn,
    required double lengthFt,
  }) {
    final diff = holeIdIn - pipeOdIn;
    if (diff <= 0 || lengthFt <= 0 || avFtMin <= 0) return 0.0;
    final viscous = (pvCp * avFtMin) / (60000.0 * diff * diff);
    final yieldTerm = ypLbf100SqFt / (200.0 * diff);
    return (viscous + yieldTerm) * lengthFt;
  }

  /// Complete Standpipe Pressure (SPP) Breakdown across Surface, String, Motor, Bit, and Annulus.
  static SppBreakdownResult calculateSppBreakdown({
    required double flowRateGpm,
    required double mudWeightPpg,
    required double pvCp,
    required double ypLbf100SqFt,
    required double dpIdIn,
    required double dpOdIn,
    required double holeIdIn,
    required double depthFt,
    required double tfaSqIn,
    double motorPressureDropPsi = 0.0,
    double correctionFactorPct = 100.0,
  }) {
    if (flowRateGpm <= 0 || depthFt <= 0) {
      return const SppBreakdownResult(
        surfaceLossPsi: 0,
        stringLossPsi: 0,
        motorLossPsi: 0,
        bitLossPsi: 0,
        annularLossPsi: 0,
        totalSppPsi: 0,
      );
    }
    final factor = (correctionFactorPct.clamp(50.0, 150.0)) / 100.0;
    final pSurf = 0.0001 * mudWeightPpg * math.pow(flowRateGpm, 1.86);
    // Internal pipe turbulent loss approximation (API RP 13D)
    final pStr = dpIdIn > 0
        ? (0.000061 * math.pow(mudWeightPpg, 0.8) * math.pow(flowRateGpm, 1.8) * math.pow(math.max(1.0, pvCp), 0.2) * depthFt) /
            math.pow(dpIdIn, 4.8)
        : 0.0;
    final pBit = bitPressureDropPsi(flowRateGpm: flowRateGpm, mudWeightPpg: mudWeightPpg, tfaSqIn: tfaSqIn);
    final av = annularVelocityFtPerMin(flowRateGpm: flowRateGpm, holeIdIn: holeIdIn, pipeOdIn: dpOdIn);
    final pAnn = binghamAnnularPressureLossPsi(
      pvCp: pvCp,
      ypLbf100SqFt: ypLbf100SqFt,
      avFtMin: av,
      holeIdIn: holeIdIn,
      pipeOdIn: dpOdIn,
      lengthFt: depthFt,
    );
    final pMot = motorPressureDropPsi.clamp(0.0, 3000.0);
    final total = (pSurf + pStr + pMot + pBit + pAnn) * factor;
    return SppBreakdownResult(
      surfaceLossPsi: pSurf * factor,
      stringLossPsi: pStr * factor,
      motorLossPsi: pMot * factor,
      bitLossPsi: pBit * factor,
      annularLossPsi: pAnn * factor,
      totalSppPsi: total,
    );
  }

  /// Smart Flow Rate Advisor (Min / Optimal / Max GPM & SPM) considering DP AV, BHA AV, and Mud Motor limits.
  static FlowAdvisorResult calculateFlowAdvisor({
    required double holeIdIn,
    required double casingIdIn,
    required double dpOdIn,
    required double maxBhaOdIn,
    required double pumpOutputBblPerStk,
    required double currentGpm,
    double avMinFtMin = 100.0,
    double avMaxFtMin = 220.0,
    bool hasMudMotor = true,
  }) {
    final annDp = math.max(1.0, holeIdIn * holeIdIn - dpOdIn * dpOdIn);
    final effBha = maxBhaOdIn.clamp(dpOdIn, holeIdIn - 0.5);
    final annBha = math.max(1.0, holeIdIn * holeIdIn - effBha * effBha);

    final qMinDp = (avMinFtMin * annDp) / 24.5;
    final qMinBha = (110.0 * annBha) / 24.5;
    final qMin = math.max(qMinDp, qMinBha);

    final qMaxDp = (avMaxFtMin * annDp) / 24.5;
    final qMaxBha = (math.max(avMaxFtMin * 1.25, 260.0) * annBha) / 24.5;
    final qMaxMotor = hasMudMotor
        ? (holeIdIn >= 12.0 ? 950.0 : (holeIdIn >= 8.0 ? 600.0 : 350.0))
        : 2500.0;
    final qMax = math.max(qMin + 20.0, math.min(qMaxMotor, math.min(qMaxDp, qMaxBha)));
    final qOpt = ((qMin + qMax) / 2.0).clamp(qMin, qMax);

    double gpmToSpm(double q) => pumpOutputBblPerStk > 0 ? q / (pumpOutputBblPerStk * 42.0) : 0.0;

    return FlowAdvisorResult(
      qMinGpm: qMin,
      qOptimalGpm: qOpt,
      qMaxGpm: qMax,
      spmMin: gpmToSpm(qMin),
      spmOptimal: gpmToSpm(qOpt),
      spmMax: gpmToSpm(qMax),
      avDpFtMin: annularVelocityFtPerMin(flowRateGpm: currentGpm, holeIdIn: holeIdIn, pipeOdIn: dpOdIn),
      avBhaFtMin: annularVelocityFtPerMin(flowRateGpm: currentGpm, holeIdIn: holeIdIn, pipeOdIn: effBha),
      avCsgFtMin: annularVelocityFtPerMin(flowRateGpm: currentGpm, holeIdIn: casingIdIn, pipeOdIn: dpOdIn),
    );
  }

  static double strokesForVolume(double volumeBbl, double pumpOutputBblPerStk) {
    if (volumeBbl <= 0 || pumpOutputBblPerStk <= 0) return 0.0;
    return volumeBbl / pumpOutputBblPerStk;
  }

  static double minutesForStrokes(double strokes, double spm) {
    if (strokes <= 0 || spm <= 0) return 0.0;
    return strokes / spm;
  }

  // =========================================================================
  // 4. WELL CONTROL (KILL SHEET — IWCF / IADC WITH INFLUX CLASSIFIER)
  // =========================================================================

  static KillSheetResult calculateKillSheet({
    required double omwPpg,
    required double lotEmwPpg,
    required double tvdFt,
    required double shoeTvdFt,
    required double sidppPsi,
    double sicpPsi = 0.0,
    double pitGainBbl = 0.0,
    double bhaAnnularCapBblPerFt = 0.045,
    required double scrPressurePsi,
    required double surfaceToBitStrokes,
    int scheduleSteps = 10,
  }) {
    final formPressure = hydrostaticPressurePsi(omwPpg, tvdFt) + sidppPsi;
    final kmw = tvdFt > 0 ? omwPpg + (sidppPsi / (0.052 * tvdFt)) : omwPpg;
    final icp = scrPressurePsi + sidppPsi;
    final fcp = omwPpg > 0 ? scrPressurePsi * (kmw / omwPpg) : scrPressurePsi;
    final maaspInit = math.max(0.0, 0.052 * (lotEmwPpg - omwPpg) * shoeTvdFt);
    final maaspFinal = math.max(0.0, 0.052 * (lotEmwPpg - kmw) * shoeTvdFt);
    final dropPer100 = surfaceToBitStrokes > 0
        ? ((icp - fcp) / surfaceToBitStrokes) * 100.0
        : 0.0;

    final influxHeight = (pitGainBbl > 0 && bhaAnnularCapBblPerFt > 0)
        ? pitGainBbl / bhaAnnularCapBblPerFt
        : 0.0;
    final influxGrad = influxHeight > 0
        ? influxGradientPsiPerFt(
            mudWeightPpg: omwPpg,
            sicpPsi: sicpPsi > 0 ? sicpPsi : sidppPsi,
            sidppPsi: sidppPsi,
            influxHeightFt: influxHeight,
          )
        : 0.0;
    final influxType = classifyInfluxType(influxGrad);

    final steps = scheduleSteps.clamp(2, 20);
    final schedule = <KillSheetScheduleRow>[];
    for (int i = 0; i <= steps; i++) {
      final frac = i / steps;
      schedule.add(
        KillSheetScheduleRow(
          percent: (frac * 100).round(),
          strokes: surfaceToBitStrokes * frac,
          drillPipePressurePsi: icp - ((icp - fcp) * frac),
        ),
      );
    }

    return KillSheetResult(
      formationPressurePsi: formPressure,
      killMudWeightPpg: kmw,
      icpPsi: icp,
      fcpPsi: fcp,
      maaspInitialPsi: maaspInit,
      maaspFinalPsi: maaspFinal,
      pressureDropPer100Stk: dropPer100,
      influxHeightFt: influxHeight,
      influxGradientPsiPerFt: influxGrad,
      influxType: influxType,
      schedule: schedule,
    );
  }

  static double influxGradientPsiPerFt({
    required double mudWeightPpg,
    required double sicpPsi,
    required double sidppPsi,
    required double influxHeightFt,
  }) {
    if (influxHeightFt <= 0) return 0.0;
    return (0.052 * mudWeightPpg) - ((sicpPsi - sidppPsi) / influxHeightFt);
  }

  static String classifyInfluxType(double gradientPsiPerFt) {
    if (gradientPsiPerFt <= 0) return 'Unknown';
    if (gradientPsiPerFt < 0.15) return 'Gas (غاز)';
    if (gradientPsiPerFt < 0.25) return 'Gas / Oil Mix (غاز وزيت)';
    if (gradientPsiPerFt < 0.40) return 'Oil (زيت)';
    return 'Salt Water (ماء مالح)';
  }

  // =========================================================================
  // 5. STUCK PIPE (FREE POINT, ZONE CLASSIFIER & OVERPULL)
  // =========================================================================

  static double pipeCrossSectionAreaSqIn(double odIn, double idIn) {
    if (odIn <= 0 || idIn < 0 || odIn <= idIn) return 0.0;
    return (math.pi / 4.0) * ((odIn * odIn) - (idIn * idIn));
  }

  static double freePointDepthFt({
    required double stretchIn,
    required double differentialPullKlb,
    required double pipeOdIn,
    required double pipeIdIn,
  }) {
    if (stretchIn <= 0 || differentialPullKlb <= 0) return 0.0;
    final area = pipeCrossSectionAreaSqIn(pipeOdIn, pipeIdIn);
    if (area <= 0) return 0.0;
    return (stretchIn * 2500.0 * area) / differentialPullKlb;
  }

  static String classifyStuckZone({
    required double freePointFt,
    required double casingShoeFt,
    required double bitDepthFt,
    required double bhaLengthFt,
    required bool isArabic,
  }) {
    if (freePointFt <= 0) return isArabic ? 'أدخل بيانات الشد والاستطالة' : 'Enter pull & stretch data';
    final bhaTop = math.max(0.0, bitDepthFt - bhaLengthFt);
    if (freePointFt <= casingShoeFt) {
      return isArabic
          ? 'الالتصاق داخل الغلاف (Casing) عند ${freePointFt.toStringAsFixed(0)} ft — اشتباه Key Seat أو انهيار غلاف'
          : 'Stuck inside Casing at ${freePointFt.toStringAsFixed(0)} ft';
    }
    if (freePointFt >= bhaTop) {
      return isArabic
          ? 'الالتصاق في منطقة مجموعة القاع (BHA) عند ${freePointFt.toStringAsFixed(0)} ft'
          : 'Stuck inside BHA section at ${freePointFt.toStringAsFixed(0)} ft';
    }
    return isArabic
        ? 'الالتصاق في مواسير الحفر (Open-Hole DP) عند ${freePointFt.toStringAsFixed(0)} ft'
        : 'Stuck in Open-Hole Drill Pipe at ${freePointFt.toStringAsFixed(0)} ft';
  }

  static double pipeGradeYieldKsi(String grade) {
    switch (grade.toUpperCase()) {
      case 'E-75':
      case 'E':
        return 75.0;
      case 'X-95':
      case 'X':
        return 95.0;
      case 'G-105':
      case 'G':
        return 105.0;
      case 'S-135':
      case 'S':
        return 135.0;
      default:
        return 105.0;
    }
  }

  static double maxSafeOverpullKlb({
    required double pipeOdIn,
    required double pipeIdIn,
    required String grade,
    required double safetyFactorPercent,
    required double currentBuoyedWeightKlb,
  }) {
    final area = pipeCrossSectionAreaSqIn(pipeOdIn, pipeIdIn);
    final yieldKlb = area * pipeGradeYieldKsi(grade);
    final safeLimitKlb = yieldKlb * (safetyFactorPercent.clamp(10.0, 100.0) / 100.0);
    return math.max(0.0, safeLimitKlb - currentBuoyedWeightKlb);
  }

  // =========================================================================
  // 6. MUD WEIGHTING (BARITE/CaCO3/HEMATITE), DILUTION & SLUG
  // =========================================================================

  static double weightingSacksPer100Bbl({
    required double initialMwPpg,
    required double targetMwPpg,
    double agentSg = 4.2,
    double sackWeightLb = 100.0,
  }) {
    final agentPpg = agentSg * 8.33;
    if (targetMwPpg <= initialMwPpg || targetMwPpg >= agentPpg || sackWeightLb <= 0) return 0.0;
    final lbPerBbl = 42.0 * agentPpg * (targetMwPpg - initialMwPpg) / (agentPpg - targetMwPpg);
    return (lbPerBbl * 100.0) / sackWeightLb;
  }

  static double dilutionVolumeBbl({
    required double initialVolBbl,
    required double initialMwPpg,
    required double targetMwPpg,
    required double baseFluidMwPpg,
  }) {
    if (initialVolBbl <= 0 || initialMwPpg <= targetMwPpg || targetMwPpg <= baseFluidMwPpg) return 0.0;
    return initialVolBbl * (initialMwPpg - targetMwPpg) / (targetMwPpg - baseFluidMwPpg);
  }

  static SlugResult calculateSlug({
    required double mudWeightPpg,
    required double slugWeightPpg,
    required double dryPipeLengthFt,
    required double pipeCapacityBblPerFt,
  }) {
    if (mudWeightPpg <= 0 || slugWeightPpg <= mudWeightPpg || dryPipeLengthFt <= 0 || pipeCapacityBblPerFt <= 0) {
      return const SlugResult(hydrostaticDropPsi: 0, slugLengthFt: 0, slugVolumeBbl: 0, pitGainBbl: 0);
    }
    final hydroDrop = 0.052 * mudWeightPpg * dryPipeLengthFt;
    final slugLen = hydroDrop / (0.052 * (slugWeightPpg - mudWeightPpg));
    final slugVol = slugLen * pipeCapacityBblPerFt;
    final pitGain = slugVol * ((slugWeightPpg / mudWeightPpg) - 1.0);
    return SlugResult(
      hydrostaticDropPsi: hydroDrop,
      slugLengthFt: slugLen,
      slugVolumeBbl: slugVol,
      pitGainBbl: pitGain,
    );
  }

  // =========================================================================
  // 7. PILLS DISPLACEMENT SCHEDULE, BALANCED PLUG & PRIMARY CASING CEMENTING
  // =========================================================================

  static List<PillDisplacementStage> calculatePillSchedule({
    required double pillVolBbl,
    required double stringVolBbl,
    required double annularVolBbl,
    required double pumpOutputBblPerStk,
    required double spm,
    double currentStrokes = 0.0,
  }) {
    double toStk(double bbl) => strokesForVolume(bbl, pumpOutputBblPerStk);
    final s1 = toStk(pillVolBbl);
    final s2 = toStk(stringVolBbl);
    final s3 = toStk(stringVolBbl + pillVolBbl);
    final s4 = toStk(stringVolBbl + annularVolBbl);
    final s5 = toStk(stringVolBbl + annularVolBbl + pillVolBbl);

    PillDisplacementStage row(String ar, String en, double atStk, double vol) {
      final rem = math.max(0.0, atStk - currentStrokes);
      return PillDisplacementStage(
        stageAr: ar,
        stageEn: en,
        atStroke: atStk,
        cumVolumeBbl: vol,
        remainingStrokes: rem,
        remainingMinutes: minutesForStrokes(rem, spm),
      );
    }

    return [
      row('اكتمال ضخ اللطخة داخل السلسلة', 'Pill Fully Pumped into String', s1, pillVolBbl),
      row('وصول مقدمة اللطخة إلى الدقاق', 'Pill Front Reaches Bit', s2, stringVolBbl),
      row('خروج كامل اللطخة من الدقاق للحلقي', 'Pill Fully Exits Bit to Annulus', s3, stringVolBbl + pillVolBbl),
      row('وصول مقدمة اللطخة إلى السطح', 'Pill Front Reaches Surface', s4, stringVolBbl + annularVolBbl),
      row('اكتمال خروج اللطخة بالكامل للسطح', 'Pill Completely Out at Surface', s5, stringVolBbl + annularVolBbl + pillVolBbl),
    ];
  }

  static BalancedPlugResult calculateBalancedPlug({
    required double bottomDepthFt,
    required double plugLengthFt,
    required double holeIdIn,
    required double pipeOdIn,
    required double pipeIdIn,
    double excessPercent = 0.0,
    double spacerAheadBbl = 0.0,
  }) {
    final annCap = annularCapacityWithWashout(
      holeIdIn: holeIdIn,
      pipeOdIn: pipeOdIn,
      washoutPercent: excessPercent,
    );
    final pipeCap = capacityBblPerFt(pipeIdIn);
    final slurryVol = plugLengthFt * (annCap + pipeCap);
    final spacerBehind = annCap > 0 ? spacerAheadBbl * (pipeCap / annCap) : 0.0;
    final plugTop = math.max(0.0, bottomDepthFt - plugLengthFt);
    final dispVol = math.max(0.0, (plugTop * pipeCap) - spacerBehind);
    return BalancedPlugResult(
      slurryVolumeBbl: slurryVol,
      spacerBehindBbl: spacerBehind,
      displacementVolumeBbl: dispVol,
      plugTopMdFt: plugTop,
    );
  }

  /// Primary Casing Cementing (Lead + Tail + Shoe Track + Casing Buoyancy / Float-Out Check).
  static PrimaryCementingResult calculatePrimaryCementing({
    required double holeIdIn,
    required double casingOdIn,
    required double casingIdIn,
    required double casingWeightLbFt,
    required double casingDepthFt,
    required double shoeTrackFt,
    required double topOfLeadFt,
    required double topOfTailFt,
    required double excessPercent,
    required double mudWeightPpg,
    required double leadMwPpg,
    required double tailMwPpg,
    double leadYieldFt3PerSx = 1.65,
    double tailYieldFt3PerSx = 1.18,
  }) {
    final annCap = annularCapacityWithWashout(
      holeIdIn: holeIdIn,
      pipeOdIn: casingOdIn,
      washoutPercent: excessPercent,
    );
    final csgCap = capacityBblPerFt(casingIdIn);
    final tailLen = math.max(0.0, casingDepthFt - topOfTailFt);
    final leadLen = math.max(0.0, topOfTailFt - topOfLeadFt);

    final leadVol = leadLen * annCap;
    final tailVol = tailLen * annCap;
    final shoeTrackVol = shoeTrackFt.clamp(0.0, casingDepthFt) * csgCap;
    final totalSlurry = leadVol + tailVol + shoeTrackVol;

    final leadSx = leadYieldFt3PerSx > 0 ? (leadVol * 5.6146) / leadYieldFt3PerSx : 0.0;
    final tailSx = tailYieldFt3PerSx > 0 ? ((tailVol + shoeTrackVol) * 5.6146) / tailYieldFt3PerSx : 0.0;
    final dispVol = math.max(0.0, casingDepthFt - shoeTrackFt) * csgCap;

    // Casing Buoyancy & Float-Out Check at Plug Bump
    final pExt = 0.052 * (topOfLeadFt * mudWeightPpg + leadLen * leadMwPpg + tailLen * tailMwPpg);
    final pInt = 0.052 * casingDepthFt * mudWeightPpg;
    final areaOut = (math.pi / 4.0) * casingOdIn * casingOdIn;
    final areaIn = (math.pi / 4.0) * casingIdIn * casingIdIn;
    final airWtKlb = (casingDepthFt * casingWeightLbFt) / 1000.0;
    final netHookLoadKlb = airWtKlb + ((pInt * areaIn) - (pExt * areaOut)) / 1000.0;

    return PrimaryCementingResult(
      leadSlurryBbl: leadVol,
      tailSlurryBbl: tailVol,
      shoeTrackBbl: shoeTrackVol,
      totalSlurryBbl: totalSlurry,
      leadSacks: leadSx,
      tailSacks: tailSx,
      displacementBbl: dispVol,
      externalHydrostaticPsi: pExt,
      internalHydrostaticPsi: pInt,
      netCasingHookLoadKlb: netHookLoadKlb,
      floatRisk: netHookLoadKlb < 10.0,
    );
  }

  // =========================================================================
  // 8. DIRECTIONAL SURVEY (MULTI-STATION CUMULATIVE + MD -> TVD INTERPOLATOR)
  // =========================================================================

  static SurveyStationResult minimumCurvature({
    required double md1,
    required double inc1Deg,
    required double azi1Deg,
    required double md2,
    required double inc2Deg,
    required double azi2Deg,
  }) {
    final dMd = md2 - md1;
    if (dMd <= 0) {
      return const SurveyStationResult(
        deltaMd: 0,
        deltaTvd: 0,
        deltaNorth: 0,
        deltaEast: 0,
        doglegDeg: 0,
        dlsDegPer100Ft: 0,
      );
    }
    const deg2Rad = math.pi / 180.0;
    final i1 = inc1Deg * deg2Rad;
    final i2 = inc2Deg * deg2Rad;
    final a1 = azi1Deg * deg2Rad;
    final a2 = azi2Deg * deg2Rad;

    final cosDl = (math.cos(i2 - i1) - math.sin(i1) * math.sin(i2) * (1.0 - math.cos(a2 - a1))).clamp(-1.0, 1.0);
    final dlRad = math.acos(cosDl);
    final rf = dlRad.abs() < 1e-7 ? 1.0 : (2.0 / dlRad) * math.tan(dlRad / 2.0);

    final dTvd = (dMd / 2.0) * (math.cos(i1) + math.cos(i2)) * rf;
    final dNorth = (dMd / 2.0) * (math.sin(i1) * math.cos(a1) + math.sin(i2) * math.cos(a2)) * rf;
    final dEast = (dMd / 2.0) * (math.sin(i1) * math.sin(a1) + math.sin(i2) * math.sin(a2)) * rf;
    final dlDeg = dlRad * (180.0 / math.pi);
    final dls = (dlDeg / dMd) * 100.0;

    return SurveyStationResult(
      deltaMd: dMd,
      deltaTvd: dTvd,
      deltaNorth: dNorth,
      deltaEast: dEast,
      doglegDeg: dlDeg,
      dlsDegPer100Ft: dls,
    );
  }

  /// Computes full cumulative trajectory table from a list of `(md, incDeg, aziDeg)` stations.
  static List<CumulativeSurveyRow> computeCumulativeTrajectory(List<(double md, double inc, double azi)> stations) {
    if (stations.isEmpty) return const [];
    final sorted = List<(double, double, double)>.from(stations)..sort((a, b) => a.$1.compareTo(b.$1));
    final rows = <CumulativeSurveyRow>[];
    double tvd = sorted.first.$1 * math.cos(sorted.first.$2 * math.pi / 180.0);
    double north = 0.0;
    double east = 0.0;

    rows.add(CumulativeSurveyRow(
      md: sorted.first.$1,
      incDeg: sorted.first.$2,
      aziDeg: sorted.first.$3,
      tvd: tvd,
      north: 0,
      east: 0,
      closure: 0,
      dlsDegPer100Ft: 0,
    ));

    for (int i = 1; i < sorted.length; i++) {
      final p1 = sorted[i - 1];
      final p2 = sorted[i];
      final step = minimumCurvature(
        md1: p1.$1,
        inc1Deg: p1.$2,
        azi1Deg: p1.$3,
        md2: p2.$1,
        inc2Deg: p2.$2,
        azi2Deg: p2.$3,
      );
      tvd += step.deltaTvd;
      north += step.deltaNorth;
      east += step.deltaEast;
      rows.add(CumulativeSurveyRow(
        md: p2.$1,
        incDeg: p2.$2,
        aziDeg: p2.$3,
        tvd: tvd,
        north: north,
        east: east,
        closure: math.sqrt(north * north + east * east),
        dlsDegPer100Ft: step.dlsDegPer100Ft,
      ));
    }
    return rows;
  }

  /// Exact Minimum Curvature interpolation for TVD/Inc/Azi/North/East at any target MD.
  static CumulativeSurveyRow interpolateTrajectoryAtMd(
    List<CumulativeSurveyRow> rows,
    double targetMd,
  ) {
    if (rows.isEmpty) {
      return CumulativeSurveyRow(md: targetMd, incDeg: 0, aziDeg: 0, tvd: targetMd, north: 0, east: 0, closure: 0, dlsDegPer100Ft: 0);
    }
    if (targetMd <= rows.first.md) {
      final tvd = targetMd * math.cos(rows.first.incDeg * math.pi / 180.0);
      return CumulativeSurveyRow(md: targetMd, incDeg: rows.first.incDeg, aziDeg: rows.first.aziDeg, tvd: tvd, north: 0, east: 0, closure: 0, dlsDegPer100Ft: 0);
    }
    for (int i = 1; i < rows.length; i++) {
      final p1 = rows[i - 1];
      final p2 = rows[i];
      if (targetMd <= p2.md) {
        final span = math.max(1e-6, p2.md - p1.md);
        final frac = ((targetMd - p1.md) / span).clamp(0.0, 1.0);
        final incInterp = p1.incDeg + (p2.incDeg - p1.incDeg) * frac;
        final dAzi = ((p2.aziDeg - p1.aziDeg + 540.0) % 360.0) - 180.0;
        final aziInterp = (p1.aziDeg + dAzi * frac + 360.0) % 360.0;
        final step = minimumCurvature(
          md1: p1.md,
          inc1Deg: p1.incDeg,
          azi1Deg: p1.aziDeg,
          md2: targetMd,
          inc2Deg: incInterp,
          azi2Deg: aziInterp,
        );
        final n = p1.north + step.deltaNorth;
        final e = p1.east + step.deltaEast;
        return CumulativeSurveyRow(
          md: targetMd,
          incDeg: incInterp,
          aziDeg: aziInterp,
          tvd: p1.tvd + step.deltaTvd,
          north: n,
          east: e,
          closure: math.sqrt(n * n + e * e),
          dlsDegPer100Ft: step.dlsDegPer100Ft,
        );
      }
    }
    // Extrapolate along final tangent
    final last = rows.last;
    final extra = targetMd - last.md;
    const d2r = math.pi / 180.0;
    final incRad = last.incDeg * d2r;
    final aziRad = last.aziDeg * d2r;
    final n = last.north + extra * math.sin(incRad) * math.cos(aziRad);
    final e = last.east + extra * math.sin(incRad) * math.sin(aziRad);
    return CumulativeSurveyRow(
      md: targetMd,
      incDeg: last.incDeg,
      aziDeg: last.aziDeg,
      tvd: last.tvd + extra * math.cos(incRad),
      north: n,
      east: e,
      closure: math.sqrt(n * n + e * e),
      dlsDegPer100Ft: 0,
    );
  }
}
