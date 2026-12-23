enum UnitSystem {
  oilfield,
  metric,
}

/// Pure unit conversion utilities between Oilfield (API US) and Metric units.
class UnitConverter {
  const UnitConverter._();

  // Length: ft <-> m
  static double ftToM(double ft) => ft * 0.3048;
  static double mToFt(double m) => m / 0.3048;

  // Diameter: in <-> mm
  static double inToMm(double inches) => inches * 25.4;
  static double mmToIn(double mm) => mm / 25.4;

  // Volume: bbl <-> m3 & L
  static double bblToM3(double bbl) => bbl * 0.158987294928;
  static double m3ToBbl(double m3) => m3 / 0.158987294928;
  static double bblToLiters(double bbl) => bbl * 158.987294928;
  static double litersToBbl(double liters) => liters / 158.987294928;

  // Density / Mud Weight: ppg <-> SG (g/cm3)
  static double ppgToSg(double ppg) => ppg / 8.33;
  static double sgToPpg(double sg) => sg * 8.33;

  // Pressure: psi <-> bar
  static double psiToBar(double psi) => psi * 0.0689475729;
  static double barToPsi(double bar) => bar / 0.0689475729;

  // Flow Rate: gpm <-> L/min
  static double gpmToLpm(double gpm) => gpm * 3.785411784;
  static double lpmToGpm(double lpm) => lpm / 3.785411784;

  // Weight / Force: klb <-> metric ton
  static double klbToTon(double klb) => klb * 0.45359237;
  static double tonToKlb(double ton) => ton / 0.45359237;

  // Linear Weight: lb/ft <-> kg/m
  static double lbFtToKgM(double lbFt) => lbFt * 1.48816394;
  static double kgMToLbFt(double kgM) => kgM / 1.48816394;

  // Velocity: ft/min <-> m/min
  static double ftMinToMMin(double ftMin) => ftMin * 0.3048;
  static double mMinToFtMin(double mMin) => mMin / 0.3048;

  // Capacity: bbl/ft <-> L/m
  static double bblFtToLM(double bblFt) => (bblFt * 158.987294928) / 0.3048;

  // Helpers that return display value based on active UnitSystem
  static double depth(double ft, UnitSystem sys) =>
      sys == UnitSystem.oilfield ? ft : ftToM(ft);
  static String depthUnit(UnitSystem sys) =>
      sys == UnitSystem.oilfield ? 'ft' : 'm';

  static double volume(double bbl, UnitSystem sys) =>
      sys == UnitSystem.oilfield ? bbl : bblToM3(bbl);
  static String volumeUnit(UnitSystem sys) =>
      sys == UnitSystem.oilfield ? 'bbl' : 'm³';

  static double mudWeight(double ppg, UnitSystem sys) =>
      sys == UnitSystem.oilfield ? ppg : ppgToSg(ppg);
  static String mudWeightUnit(UnitSystem sys) =>
      sys == UnitSystem.oilfield ? 'ppg' : 'SG';

  static double pressure(double psi, UnitSystem sys) =>
      sys == UnitSystem.oilfield ? psi : psiToBar(psi);
  static String pressureUnit(UnitSystem sys) =>
      sys == UnitSystem.oilfield ? 'psi' : 'bar';

  static double flowRate(double gpm, UnitSystem sys) =>
      sys == UnitSystem.oilfield ? gpm : gpmToLpm(gpm);
  static String flowRateUnit(UnitSystem sys) =>
      sys == UnitSystem.oilfield ? 'GPM' : 'LPM';

  static double weightKlb(double klb, UnitSystem sys) =>
      sys == UnitSystem.oilfield ? klb : klbToTon(klb);
  static String weightUnit(UnitSystem sys) =>
      sys == UnitSystem.oilfield ? 'klb' : 'ton';

  static double velocity(double ftMin, UnitSystem sys) =>
      sys == UnitSystem.oilfield ? ftMin : ftMinToMMin(ftMin);
  static String velocityUnit(UnitSystem sys) =>
      sys == UnitSystem.oilfield ? 'ft/min' : 'm/min';
}
