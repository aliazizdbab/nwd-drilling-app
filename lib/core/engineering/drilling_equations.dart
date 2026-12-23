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
  final double maaspPsi;
  final double pressureDropPer100Stk;
  final List<KillSheetScheduleRow> schedule;

  const KillSheetResult({
    required this.formationPressurePsi,
    required this.killMudWeightPpg,
    required this.icpPsi,
    required this.fcpPsi,
    required this.maaspPsi,
    required this.pressureDropPer100Stk,
    required this.schedule,
  });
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

/// Verified API / IADC / IFP Drilling Engineering Equations Engine.
/// All internal calculations use Oilfield API units (ft, in, bbl, ppg, psi, gpm, klb).
class DrillingEquations {
  const DrillingEquations._();

  // =========================================================================
  // 1. CAPACITIES & DISPLACEMENTS
  // =========================================================================

  /// Internal capacity of a pipe or open hole in bbl/ft.
  static double capacityBblPerFt(double idIn) {
    if (idIn <= 0) return 0.0;
    return (idIn * idIn) / 1029.4;
  }

  /// Annular capacity between hole/casing ID and pipe OD in bbl/ft.
  static double annularCapacityBblPerFt(double holeIdIn, double pipeOdIn) {
    if (holeIdIn <= 0 || pipeOdIn < 0 || holeIdIn <= pipeOdIn) return 0.0;
    return ((holeIdIn * holeIdIn) - (pipeOdIn * pipeOdIn)) / 1029.4;
  }

  /// Open-hole annular capacity including washout percentage (e.g. 10 = +10%).
  static double annularCapacityWithWashout({
    required double holeIdIn,
    required double pipeOdIn,
    double washoutPercent = 0.0,
  }) {
    final base = annularCapacityBblPerFt(holeIdIn, pipeOdIn);
    final factor = 1.0 + (washoutPercent.clamp(0.0, 200.0) / 100.0);
    return base * factor;
  }

  /// Closed-end displacement (full OD) in bbl/ft.
  static double closedEndDisplacementBblPerFt(double odIn) {
    if (odIn <= 0) return 0.0;
    return (odIn * odIn) / 1029.4;
  }

  /// Open-end steel displacement from OD & ID in bbl/ft.
  static double openEndDisplacementBblPerFt(double odIn, double idIn) {
    if (odIn <= 0 || idIn < 0 || odIn <= idIn) return 0.0;
    return ((odIn * odIn) - (idIn * idIn)) / 1029.4;
  }

  /// Steel displacement from linear weight (lb/ft): wt / 2747 bbl/ft.
  static double steelDisplacementFromWeightBblPerFt(double weightLbPerFt) {
    if (weightLbPerFt <= 0) return 0.0;
    return weightLbPerFt / 2747.0;
  }

  // =========================================================================
  // 2. HYDROSTATICS, BUOYANCY & BHA
  // =========================================================================

  /// Buoyancy Factor (steel density = 65.44 ppg).
  static double buoyancyFactor(double mudWeightPpg) {
    if (mudWeightPpg <= 0) return 1.0;
    return (1.0 - (mudWeightPpg / 65.44)).clamp(0.0, 1.0);
  }

  /// Hydrostatic pressure in psi = 0.052 * MW (ppg) * TVD (ft).
  static double hydrostaticPressurePsi(double mudWeightPpg, double tvdFt) {
    if (mudWeightPpg <= 0 || tvdFt <= 0) return 0.0;
    return 0.052 * mudWeightPpg * tvdFt;
  }

  /// Pressure gradient in psi/ft = 0.052 * MW (ppg).
  static double pressureGradientPsiPerFt(double mudWeightPpg) {
    if (mudWeightPpg <= 0) return 0.0;
    return 0.052 * mudWeightPpg;
  }

  /// Equivalent Mud Weight (ppg) from pressure (psi) and TVD (ft).
  static double equivalentMudWeightPpg(double pressurePsi, double tvdFt) {
    if (tvdFt <= 0 || pressurePsi <= 0) return 0.0;
    return pressurePsi / (0.052 * tvdFt);
  }

  /// Equivalent Circulating Density (ECD) in ppg.
  static double ecdPpg({
    required double mudWeightPpg,
    required double annularPressureLossPsi,
    required double tvdFt,
  }) {
    if (tvdFt <= 0) return mudWeightPpg;
    return mudWeightPpg + (annularPressureLossPsi / (0.052 * tvdFt));
  }

  /// Required BHA air weight (klb) to achieve target WOB with neutral point safety factor.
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

  // =========================================================================
  // 3. PUMP OUTPUT & HYDRAULICS
  // =========================================================================

  /// Triplex pump output in bbl/stk.
  static double triplexPumpOutputBblPerStk({
    required double linerIdIn,
    required double strokeLengthIn,
    double efficiencyPercent = 95.0,
  }) {
    if (linerIdIn <= 0 || strokeLengthIn <= 0 || efficiencyPercent <= 0) {
      return 0.0;
    }
    return 0.000243 *
        linerIdIn *
        linerIdIn *
        strokeLengthIn *
        (efficiencyPercent / 100.0);
  }

  /// Duplex double-acting pump output in bbl/stk.
  static double duplexPumpOutputBblPerStk({
    required double linerIdIn,
    required double rodOdIn,
    required double strokeLengthIn,
    double efficiencyPercent = 90.0,
  }) {
    if (linerIdIn <= 0 || strokeLengthIn <= 0 || efficiencyPercent <= 0) {
      return 0.0;
    }
    final term = (2.0 * linerIdIn * linerIdIn) - (rodOdIn * rodOdIn);
    if (term <= 0) return 0.0;
    return 0.000162 * strokeLengthIn * term * (efficiencyPercent / 100.0);
  }

  /// Flow rate in GPM from pump output (bbl/stk) and SPM.
  static double flowRateGpm({
    required double pumpOutputBblPerStk,
    required double spm,
  }) {
    if (pumpOutputBblPerStk <= 0 || spm <= 0) return 0.0;
    return pumpOutputBblPerStk * spm * 42.0;
  }

  /// Annular Velocity (AV) in ft/min.
  static double annularVelocityFtPerMin({
    required double flowRateGpm,
    required double holeIdIn,
    required double pipeOdIn,
  }) {
    final denom = (holeIdIn * holeIdIn) - (pipeOdIn * pipeOdIn);
    if (flowRateGpm <= 0 || denom <= 0) return 0.0;
    return (24.5 * flowRateGpm) / denom;
  }

  /// Total Flow Area (TFA) in sq in for bit nozzles given in 1/32 inch.
  static double totalFlowAreaSqIn(List<double> nozzleSizes32nd) {
    double sumSq = 0.0;
    for (final n in nozzleSizes32nd) {
      if (n > 0) sumSq += n * n;
    }
    return sumSq / 1303.8;
  }

  /// Bit Pressure Drop in psi (API standard with Cd = 0.95 -> 10858).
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

  /// Bit Hydraulic Horsepower (HHP).
  static double bitHydraulicHorsepower({
    required double bitPressureDropPsi,
    required double flowRateGpm,
  }) {
    if (bitPressureDropPsi <= 0 || flowRateGpm <= 0) return 0.0;
    return (bitPressureDropPsi * flowRateGpm) / 1714.0;
  }

  /// Hydraulic Horsepower per square inch of bit area (HSI).
  static double hsi({
    required double bitHhp,
    required double bitSizeIn,
  }) {
    if (bitHhp <= 0 || bitSizeIn <= 0) return 0.0;
    return bitHhp / (0.785398 * bitSizeIn * bitSizeIn);
  }

  /// Nozzle Jet Velocity in ft/sec.
  static double nozzleVelocityFtPerSec({
    required double flowRateGpm,
    required double tfaSqIn,
  }) {
    if (flowRateGpm <= 0 || tfaSqIn <= 0) return 0.0;
    return (0.32086 * flowRateGpm) / tfaSqIn;
  }

  /// Jet Impact Force in lbf.
  static double jetImpactForceLbf({
    required double flowRateGpm,
    required double mudWeightPpg,
    required double bitPressureDropPsi,
  }) {
    if (flowRateGpm <= 0 || mudWeightPpg <= 0 || bitPressureDropPsi <= 0) {
      return 0.0;
    }
    return 0.0173 * flowRateGpm * math.sqrt(mudWeightPpg * bitPressureDropPsi);
  }

  /// Bingham Plastic Annular Pressure Loss (psi).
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

  /// Strokes required to pump a given volume (bbl).
  static double strokesForVolume(double volumeBbl, double pumpOutputBblPerStk) {
    if (volumeBbl <= 0 || pumpOutputBblPerStk <= 0) return 0.0;
    return volumeBbl / pumpOutputBblPerStk;
  }

  /// Time in minutes to pump a given number of strokes at SPM.
  static double minutesForStrokes(double strokes, double spm) {
    if (strokes <= 0 || spm <= 0) return 0.0;
    return strokes / spm;
  }

  // =========================================================================
  // 4. WELL CONTROL (KILL SHEET — IADC / IWCF)
  // =========================================================================

  static KillSheetResult calculateKillSheet({
    required double omwPpg,
    required double lotEmwPpg,
    required double tvdFt,
    required double shoeTvdFt,
    required double sidppPsi,
    required double scrPressurePsi,
    required double surfaceToBitStrokes,
    int scheduleSteps = 10,
  }) {
    final formPressure = hydrostaticPressurePsi(omwPpg, tvdFt) + sidppPsi;
    final kmw = tvdFt > 0 ? omwPpg + (sidppPsi / (0.052 * tvdFt)) : omwPpg;
    final icp = scrPressurePsi + sidppPsi;
    final fcp = omwPpg > 0 ? scrPressurePsi * (kmw / omwPpg) : scrPressurePsi;
    final maasp = 0.052 * (lotEmwPpg - omwPpg) * shoeTvdFt;
    final dropPer100 = surfaceToBitStrokes > 0
        ? ((icp - fcp) / surfaceToBitStrokes) * 100.0
        : 0.0;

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
      maaspPsi: maasp,
      pressureDropPer100Stk: dropPer100,
      schedule: schedule,
    );
  }

  /// Estimate kick influx gradient (psi/ft).
  static double influxGradientPsiPerFt({
    required double mudWeightPpg,
    required double sicpPsi,
    required double sidppPsi,
    required double influxHeightFt,
  }) {
    if (influxHeightFt <= 0) return 0.0;
    return (0.052 * mudWeightPpg) - ((sicpPsi - sidppPsi) / influxHeightFt);
  }

  /// Classify kick fluid type from gradient (psi/ft).
  static String classifyInfluxType(double gradientPsiPerFt) {
    if (gradientPsiPerFt <= 0) return 'Unknown';
    if (gradientPsiPerFt < 0.15) return 'Gas';
    if (gradientPsiPerFt < 0.25) return 'Gas / Oil Mix';
    if (gradientPsiPerFt < 0.40) return 'Oil';
    return 'Salt Water';
  }

  // =========================================================================
  // 5. STUCK PIPE (FREE POINT & OVERPULL)
  // =========================================================================

  static double pipeCrossSectionAreaSqIn(double odIn, double idIn) {
    if (odIn <= 0 || idIn < 0 || odIn <= idIn) return 0.0;
    return (math.pi / 4.0) * ((odIn * odIn) - (idIn * idIn));
  }

  /// Free Point Depth (ft) from differential stretch (in) and differential pull (klb).
  /// Formula: L = (e * E * A) / (12 * dP_lbf) = (e * 2500 * A) / dP_klb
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

  /// Minimum yield strength (ksi) for standard API Drill Pipe grades.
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

  /// Maximum safe overpull (klb) given grade, safety factor %, and current buoyed weight (klb).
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
  // 6. MUD WEIGHTING, DILUTION & SLUG
  // =========================================================================

  /// Sacks of weighting material (Barite SG 4.2 or CaCO3 SG 2.7) needed per 100 bbl.
  static double weightingSacksPer100Bbl({
    required double initialMwPpg,
    required double targetMwPpg,
    double agentSg = 4.2,
    double sackWeightLb = 100.0,
  }) {
    final agentPpg = agentSg * 8.33;
    if (targetMwPpg <= initialMwPpg || targetMwPpg >= agentPpg || sackWeightLb <= 0) {
      return 0.0;
    }
    final lbPerBbl = 42.0 * agentPpg * (targetMwPpg - initialMwPpg) / (agentPpg - targetMwPpg);
    return (lbPerBbl * 100.0) / sackWeightLb;
  }

  /// Volume of base fluid (bbl) required to reduce mud weight from initialMw to targetMw.
  static double dilutionVolumeBbl({
    required double initialVolBbl,
    required double initialMwPpg,
    required double targetMwPpg,
    required double baseFluidMwPpg,
  }) {
    if (initialVolBbl <= 0 ||
        initialMwPpg <= targetMwPpg ||
        targetMwPpg <= baseFluidMwPpg) {
      return 0.0;
    }
    return initialVolBbl * (initialMwPpg - targetMwPpg) / (targetMwPpg - baseFluidMwPpg);
  }

  /// Heavy Slug calculation for pulling dry pipe.
  static SlugResult calculateSlug({
    required double mudWeightPpg,
    required double slugWeightPpg,
    required double dryPipeLengthFt,
    required double pipeCapacityBblPerFt,
  }) {
    if (mudWeightPpg <= 0 ||
        slugWeightPpg <= mudWeightPpg ||
        dryPipeLengthFt <= 0 ||
        pipeCapacityBblPerFt <= 0) {
      return const SlugResult(
        hydrostaticDropPsi: 0,
        slugLengthFt: 0,
        slugVolumeBbl: 0,
        pitGainBbl: 0,
      );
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
  // 7. BALANCED CEMENT PLUG
  // =========================================================================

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

  // =========================================================================
  // 8. DIRECTIONAL SURVEY (MINIMUM CURVATURE METHOD)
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

    final cosDl = (math.cos(i2 - i1) -
            math.sin(i1) * math.sin(i2) * (1.0 - math.cos(a2 - a1)))
        .clamp(-1.0, 1.0);
    final dlRad = math.acos(cosDl);
    final rf = dlRad.abs() < 1e-7 ? 1.0 : (2.0 / dlRad) * math.tan(dlRad / 2.0);

    final dTvd = (dMd / 2.0) * (math.cos(i1) + math.cos(i2)) * rf;
    final dNorth = (dMd / 2.0) *
        (math.sin(i1) * math.cos(a1) + math.sin(i2) * math.cos(a2)) *
        rf;
    final dEast = (dMd / 2.0) *
        (math.sin(i1) * math.sin(a1) + math.sin(i2) * math.sin(a2)) *
        rf;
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
}
