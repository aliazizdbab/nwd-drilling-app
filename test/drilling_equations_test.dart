import 'package:flutter_test/flutter_test.dart';
import 'package:nwd_drilling_app/core/engineering/drilling_equations.dart';
import 'package:nwd_drilling_app/core/units/unit_converter.dart';

void main() {
  group('UnitConverter', () {
    test('round-trip conversions are accurate', () {
      expect(UnitConverter.mToFt(UnitConverter.ftToM(10000)), closeTo(10000, 1e-6));
      expect(UnitConverter.mmToIn(UnitConverter.inToMm(8.5)), closeTo(8.5, 1e-6));
      expect(UnitConverter.m3ToBbl(UnitConverter.bblToM3(500)), closeTo(500, 1e-6));
      expect(UnitConverter.sgToPpg(UnitConverter.ppgToSg(12.5)), closeTo(12.5, 1e-6));
      expect(UnitConverter.barToPsi(UnitConverter.psiToBar(3000)), closeTo(3000, 1e-6));
      expect(UnitConverter.lpmToGpm(UnitConverter.gpmToLpm(450)), closeTo(450, 1e-6));
      expect(UnitConverter.tonToKlb(UnitConverter.klbToTon(250)), closeTo(250, 1e-6));
    });
  });

  group('DrillingEquations - Capacities & Displacements', () {
    test('5 inch 19.5 lb/ft DP capacity and displacement', () {
      // 5" OD, 4.276" ID
      expect(DrillingEquations.capacityBblPerFt(4.276), closeTo(0.01776, 0.0001));
      expect(DrillingEquations.closedEndDisplacementBblPerFt(5.0), closeTo(0.02429, 0.0001));
      expect(DrillingEquations.openEndDisplacementBblPerFt(5.0, 4.276), closeTo(0.00652, 0.0001));
      expect(DrillingEquations.steelDisplacementFromWeightBblPerFt(19.5), closeTo(0.00710, 0.0001));
    });

    test('8.5 inch hole x 5 inch DP annular capacity with washout', () {
      final base = DrillingEquations.annularCapacityBblPerFt(8.5, 5.0);
      expect(base, closeTo(0.04590, 0.0001));
      final with10 = DrillingEquations.annularCapacityWithWashout(
        holeIdIn: 8.5,
        pipeOdIn: 5.0,
        washoutPercent: 10.0,
      );
      expect(with10, closeTo(base * 1.1, 1e-6));
    });
  });

  group('DrillingEquations - Hydrostatics, Buoyancy & BHA', () {
    test('hydrostatic pressure, buoyancy factor, ECD', () {
      // 12.0 ppg at 10,000 ft TVD -> 6240 psi
      expect(DrillingEquations.hydrostaticPressurePsi(12.0, 10000), closeTo(6240.0, 0.1));
      // BF for 12.0 ppg -> 1 - 12/65.44 = 0.8166
      expect(DrillingEquations.buoyancyFactor(12.0), closeTo(0.8166, 0.001));
      // ECD with 260 psi annular loss at 10,000 ft -> 12.0 + 0.5 = 12.5 ppg
      expect(
        DrillingEquations.ecdPpg(
          mudWeightPpg: 12.0,
          annularPressureLossPsi: 260.0,
          tvdFt: 10000.0,
        ),
        closeTo(12.5, 0.001),
      );
    });

    test('required BHA air weight for 30 klb WOB vertical well', () {
      final req = DrillingEquations.requiredBhaAirWeightKlb(
        targetWobKlb: 30.0,
        mudWeightPpg: 10.0,
        inclinationDeg: 0.0,
        neutralPointPercent: 80.0,
      );
      // BF = 0.8472, 30 / (0.8472 * 0.8) = 44.26 klb
      expect(req, closeTo(44.26, 0.1));
    });
  });

  group('DrillingEquations - Pump & Hydraulics', () {
    test('triplex pump output and GPM', () {
      // 6.5" liner, 12" stroke, 95% eff -> 0.000243 * 42.25 * 12 * 0.95 = 0.11705 bbl/stk
      final out = DrillingEquations.triplexPumpOutputBblPerStk(
        linerIdIn: 6.5,
        strokeLengthIn: 12.0,
        efficiencyPercent: 95.0,
      );
      expect(out, closeTo(0.11705, 0.0002));
      final gpm = DrillingEquations.flowRateGpm(pumpOutputBblPerStk: out, spm: 100);
      expect(gpm, closeTo(491.6, 1.0));
    });

    test('bit nozzles TFA, bit pressure drop, HHP, HSI, AV', () {
      // 3 x 12/32" nozzles -> TFA = 3 * 144 / 1303.8 = 0.3313 sq in
      final tfa = DrillingEquations.totalFlowAreaSqIn([12, 12, 12]);
      expect(tfa, closeTo(0.3313, 0.001));
      final dpBit = DrillingEquations.bitPressureDropPsi(
        flowRateGpm: 400,
        mudWeightPpg: 10.0,
        tfaSqIn: tfa,
      );
      expect(dpBit, closeTo(1342.4, 5.0));
      final hhp = DrillingEquations.bitHydraulicHorsepower(
        bitPressureDropPsi: dpBit,
        flowRateGpm: 400,
      );
      expect(hhp, closeTo(313.3, 2.0));
      final av = DrillingEquations.annularVelocityFtPerMin(
        flowRateGpm: 400,
        holeIdIn: 8.5,
        pipeOdIn: 5.0,
      );
      expect(av, closeTo(207.4, 0.5));
    });
  });

  group('DrillingEquations - Well Control (Kill Sheet)', () {
    test('IWCF standard kill sheet values', () {
      final res = DrillingEquations.calculateKillSheet(
        omwPpg: 10.0,
        lotEmwPpg: 14.0,
        tvdFt: 10000.0,
        shoeTvdFt: 5000.0,
        sidppPsi: 520.0,
        scrPressurePsi: 600.0,
        surfaceToBitStrokes: 1000.0,
      );
      // KMW = 10 + 520 / (0.052 * 10000) = 11.0 ppg
      expect(res.killMudWeightPpg, closeTo(11.0, 0.001));
      // ICP = 600 + 520 = 1120 psi
      expect(res.icpPsi, closeTo(1120.0, 0.1));
      // FCP = 600 * (11 / 10) = 660 psi
      expect(res.fcpPsi, closeTo(660.0, 0.1));
      // MAASP = 0.052 * (14 - 10) * 5000 = 1040 psi
      expect(res.maaspPsi, closeTo(1040.0, 0.1));
      expect(res.schedule.length, 11);
      expect(res.schedule.first.drillPipePressurePsi, closeTo(1120.0, 0.1));
      expect(res.schedule.last.drillPipePressurePsi, closeTo(660.0, 0.1));
    });
  });

  group('DrillingEquations - Stuck Pipe, Mud Weighting, Slug & Survey', () {
    test('free point depth', () {
      // 5" OD, 4.276" ID -> A = 5.2746 sq in. Stretch 12 in at 50 klb pull -> L = 3164.8 ft
      final fp = DrillingEquations.freePointDepthFt(
        stretchIn: 12.0,
        differentialPullKlb: 50.0,
        pipeOdIn: 5.0,
        pipeIdIn: 4.276,
      );
      expect(fp, closeTo(3164.8, 2.0));
    });

    test('barite weighting sacks per 100 bbl', () {
      // Raise 10.0 ppg to 12.0 ppg using Barite SG 4.2 -> ~127.9 sacks/100 bbl
      final sx = DrillingEquations.weightingSacksPer100Bbl(
        initialMwPpg: 10.0,
        targetMwPpg: 12.0,
      );
      expect(sx, closeTo(127.9, 0.5));
    });

    test('heavy slug calculation', () {
      final slug = DrillingEquations.calculateSlug(
        mudWeightPpg: 10.0,
        slugWeightPpg: 12.0,
        dryPipeLengthFt: 200.0,
        pipeCapacityBblPerFt: 0.01776,
      );
      // Slug len = 200 * 10 / 2 = 1000 ft -> Vol = 17.76 bbl -> Pit gain = 3.552 bbl
      expect(slug.slugLengthFt, closeTo(1000.0, 0.1));
      expect(slug.slugVolumeBbl, closeTo(17.76, 0.02));
      expect(slug.pitGainBbl, closeTo(3.552, 0.01));
    });

    test('minimum curvature vertical and inclined survey', () {
      final vertical = DrillingEquations.minimumCurvature(
        md1: 1000,
        inc1Deg: 0,
        azi1Deg: 0,
        md2: 1100,
        inc2Deg: 0,
        azi2Deg: 0,
      );
      expect(vertical.deltaTvd, closeTo(100.0, 1e-6));
      expect(vertical.dlsDegPer100Ft, closeTo(0.0, 1e-6));

      final build = DrillingEquations.minimumCurvature(
        md1: 1000,
        inc1Deg: 0,
        azi1Deg: 0,
        md2: 1100,
        inc2Deg: 3,
        azi2Deg: 90,
      );
      expect(build.dlsDegPer100Ft, closeTo(3.0, 0.01));
      expect(build.deltaTvd, lessThan(100.0));
      expect(build.deltaEast, greaterThan(0.0));
    });
  });
}
