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

  group('DrillingEquations - Capacities, Washout Modes & Displacements', () {
    test('5 inch 19.5 lb/ft DP capacity and displacement', () {
      expect(DrillingEquations.capacityBblPerFt(4.276), closeTo(0.01776, 0.0001));
      expect(DrillingEquations.closedEndDisplacementBblPerFt(5.0), closeTo(0.02429, 0.0001));
      expect(DrillingEquations.openEndDisplacementBblPerFt(5.0, 4.276), closeTo(0.00652, 0.0001));
      expect(DrillingEquations.steelDisplacementFromWeightBblPerFt(19.5), closeTo(0.00710, 0.0001));
    });

    test('8.5 inch hole x 5 inch DP annular capacity in vol and dia washout modes', () {
      final base = DrillingEquations.annularCapacityBblPerFt(8.5, 5.0);
      expect(base, closeTo(0.04590, 0.0001));
      final vol10 = DrillingEquations.annularCapacityWithWashout(
        holeIdIn: 8.5,
        pipeOdIn: 5.0,
        washoutPercent: 10.0,
        washoutMode: 'vol',
      );
      final dia10 = DrillingEquations.annularCapacityWithWashout(
        holeIdIn: 8.5,
        pipeOdIn: 5.0,
        washoutPercent: 10.0,
        washoutMode: 'dia',
      );
      expect(vol10, closeTo(base * 1.1, 1e-6));
      expect(dia10, greaterThan(vol10));
    });
  });

  group('DrillingEquations - Hydrostatics, BHA & IFP Drill Stem Design', () {
    test('hydrostatic pressure, buoyancy factor, ECD', () {
      expect(DrillingEquations.hydrostaticPressurePsi(12.0, 10000), closeTo(6240.0, 0.1));
      expect(DrillingEquations.buoyancyFactor(12.0), closeTo(0.8166, 0.001));
      expect(
        DrillingEquations.ecdPpg(mudWeightPpg: 12.0, annularPressureLossPsi: 260.0, tvdFt: 10000.0),
        closeTo(12.5, 0.001),
      );
    });

    test('required BHA air weight, max torque under tension, critical buckling force', () {
      final req = DrillingEquations.requiredBhaAirWeightKlb(
        targetWobKlb: 30.0,
        mudWeightPpg: 10.0,
        inclinationDeg: 0.0,
        neutralPointPercent: 80.0,
      );
      expect(req, closeTo(44.26, 0.1));

      final tAllow = DrillingEquations.maxAllowableTorqueFtLb(
        actualTensionKlb: 200,
        yieldTensionKlb: 400,
        pureMakeUpTorqueFtLb: 28500,
      );
      expect(tAllow, closeTo(28500 * 0.866025, 10.0));

      final fBuck = DrillingEquations.criticalBucklingForceKlb(
        pipeOdIn: 5.0,
        pipeIdIn: 4.276,
        holeIdIn: 8.5,
        buoyedWeightLbFt: 16.5,
        inclinationDeg: 30.0,
      );
      expect(fBuck, greaterThan(15.0));
    });
  });

  group('DrillingEquations - Pump, Hydraulics, SPP Breakdown & Smart Flow Advisor', () {
    test('triplex pump output and GPM', () {
      final out = DrillingEquations.triplexPumpOutputBblPerStk(
        linerIdIn: 6.5,
        strokeLengthIn: 12.0,
        efficiencyPercent: 95.0,
      );
      expect(out, closeTo(0.11705, 0.0002));
      expect(DrillingEquations.flowRateGpm(pumpOutputBblPerStk: out, spm: 100), closeTo(491.6, 1.0));
    });

    test('bit nozzles TFA, bit drop, HHP, SPP breakdown & flow advisor', () {
      final tfa = DrillingEquations.totalFlowAreaSqIn([12, 12, 12]);
      expect(tfa, closeTo(0.3313, 0.001));
      final dpBit = DrillingEquations.bitPressureDropPsi(flowRateGpm: 400, mudWeightPpg: 10.0, tfaSqIn: tfa);
      expect(dpBit, closeTo(1342.4, 5.0));

      final spp = DrillingEquations.calculateSppBreakdown(
        flowRateGpm: 400,
        mudWeightPpg: 10.8,
        pvCp: 18,
        ypLbf100SqFt: 14,
        dpIdIn: 4.276,
        dpOdIn: 5.0,
        holeIdIn: 8.5,
        depthFt: 8420,
        tfaSqIn: tfa,
        motorPressureDropPsi: 250,
      );
      expect(spp.totalSppPsi, closeTo(spp.surfaceLossPsi + spp.stringLossPsi + spp.motorLossPsi + spp.bitLossPsi + spp.annularLossPsi, 0.1));
      expect(spp.motorLossPsi, closeTo(250, 0.1));

      final adv = DrillingEquations.calculateFlowAdvisor(
        holeIdIn: 8.5,
        casingIdIn: 8.681,
        dpOdIn: 5.0,
        maxBhaOdIn: 6.5,
        pumpOutputBblPerStk: 0.10,
        currentGpm: 350,
      );
      expect(adv.qMinGpm, lessThan(adv.qOptimalGpm));
      expect(adv.qOptimalGpm, lessThan(adv.qMaxGpm));
    });
  });

  group('DrillingEquations - Well Control, Stuck Pipe, Mud, Cementing & Multi-Station Survey', () {
    test('IWCF kill sheet with influx classifier & final MAASP', () {
      final res = DrillingEquations.calculateKillSheet(
        omwPpg: 10.0,
        lotEmwPpg: 14.0,
        tvdFt: 10000.0,
        shoeTvdFt: 5000.0,
        sidppPsi: 520.0,
        sicpPsi: 700.0,
        pitGainBbl: 20.0,
        bhaAnnularCapBblPerFt: 0.045,
        scrPressurePsi: 600.0,
        surfaceToBitStrokes: 1000.0,
      );
      expect(res.killMudWeightPpg, closeTo(11.0, 0.001));
      expect(res.icpPsi, closeTo(1120.0, 0.1));
      expect(res.fcpPsi, closeTo(660.0, 0.1));
      expect(res.maaspInitialPsi, closeTo(1040.0, 0.1));
      expect(res.maaspFinalPsi, closeTo(780.0, 0.1));
      expect(res.influxType, contains('Gas'));
    });

    test('free point, barite/hematite weighting, dilution, slug & pill stages', () {
      expect(
        DrillingEquations.freePointDepthFt(stretchIn: 12.0, differentialPullKlb: 50.0, pipeOdIn: 5.0, pipeIdIn: 4.276),
        closeTo(3164.8, 2.0),
      );
      expect(
        DrillingEquations.weightingSacksPer100Bbl(initialMwPpg: 10.0, targetMwPpg: 12.0),
        closeTo(127.9, 0.5),
      );
      expect(
        DrillingEquations.dilutionVolumeBbl(initialVolBbl: 500, initialMwPpg: 12.0, targetMwPpg: 11.0, baseFluidMwPpg: 8.33),
        closeTo(187.27, 0.5),
      );
      final slug = DrillingEquations.calculateSlug(
        mudWeightPpg: 10.0,
        slugWeightPpg: 12.0,
        dryPipeLengthFt: 200.0,
        pipeCapacityBblPerFt: 0.01776,
      );
      expect(slug.slugVolumeBbl, closeTo(17.76, 0.02));
      expect(slug.pitGainBbl, closeTo(3.552, 0.01));

      final stages = DrillingEquations.calculatePillSchedule(
        pillVolBbl: 30,
        stringVolBbl: 150,
        annularVolBbl: 400,
        pumpOutputBblPerStk: 0.1,
        spm: 75,
      );
      expect(stages.length, 5);
      expect(stages.last.atStroke, closeTo(5800, 1.0));
    });

    test('primary casing cementing lead/tail and buoyancy check', () {
      final cem = DrillingEquations.calculatePrimaryCementing(
        holeIdIn: 12.25,
        casingOdIn: 9.625,
        casingIdIn: 8.681,
        casingWeightLbFt: 47.0,
        casingDepthFt: 5200,
        shoeTrackFt: 80,
        topOfLeadFt: 0,
        topOfTailFt: 4200,
        excessPercent: 25,
        mudWeightPpg: 10.0,
        leadMwPpg: 12.5,
        tailMwPpg: 15.8,
      );
      expect(cem.leadSlurryBbl, greaterThan(0));
      expect(cem.tailSlurryBbl, greaterThan(0));
      expect(cem.totalSlurryBbl, closeTo(cem.leadSlurryBbl + cem.tailSlurryBbl + cem.shoeTrackBbl, 0.1));
      expect(cem.externalHydrostaticPsi, greaterThan(cem.internalHydrostaticPsi));
    });

    test('multi-station cumulative trajectory and MD -> TVD interpolation', () {
      final traj = DrillingEquations.computeCumulativeTrajectory([
        (0.0, 0.0, 0.0),
        (3000.0, 0.0, 0.0),
        (4000.0, 15.0, 90.0),
        (6000.0, 30.0, 90.0),
      ]);
      expect(traj.length, 4);
      expect(traj[1].tvd, closeTo(3000.0, 0.1));
      expect(traj.last.tvd, lessThan(6000.0));
      expect(traj.last.east, greaterThan(0.0));

      final mid = DrillingEquations.interpolateTrajectoryAtMd(traj, 5000.0);
      expect(mid.md, 5000.0);
      expect(mid.incDeg, closeTo(22.5, 0.1));
      expect(mid.tvd, greaterThan(traj[2].tvd));
      expect(mid.tvd, lessThan(traj[3].tvd));
    });
  });
}
