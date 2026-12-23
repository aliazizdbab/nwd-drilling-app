import 'package:nwd_drilling_app/core/engineering/drilling_equations.dart';

class TallyJoint {
  final String id;
  final int standNo;
  final int jointNo;
  final String pipeName;
  final double odIn;
  final double idIn;
  final double weightLbFt;
  final double lengthFt;
  final String notes;

  const TallyJoint({
    required this.id,
    required this.standNo,
    required this.jointNo,
    required this.pipeName,
    required this.odIn,
    required this.idIn,
    required this.weightLbFt,
    required this.lengthFt,
    this.notes = '',
  });

  TallyJoint copyWith({int? standNo, int? jointNo, double? lengthFt, String? notes}) => TallyJoint(
        id: id,
        standNo: standNo ?? this.standNo,
        jointNo: jointNo ?? this.jointNo,
        pipeName: pipeName,
        odIn: odIn,
        idIn: idIn,
        weightLbFt: weightLbFt,
        lengthFt: lengthFt ?? this.lengthFt,
        notes: notes ?? this.notes,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'standNo': standNo,
        'jointNo': jointNo,
        'pipeName': pipeName,
        'odIn': odIn,
        'idIn': idIn,
        'weightLbFt': weightLbFt,
        'lengthFt': lengthFt,
        'notes': notes,
      };

  factory TallyJoint.fromJson(Map<String, dynamic> j) => TallyJoint(
        id: (j['id'] ?? '').toString(),
        standNo: (j['standNo'] as num?)?.toInt() ?? 1,
        jointNo: (j['jointNo'] as num?)?.toInt() ?? 1,
        pipeName: (j['pipeName'] ?? '5" DP 19.50#').toString(),
        odIn: (j['odIn'] as num?)?.toDouble() ?? 5.0,
        idIn: (j['idIn'] as num?)?.toDouble() ?? 4.276,
        weightLbFt: (j['weightLbFt'] as num?)?.toDouble() ?? 19.5,
        lengthFt: (j['lengthFt'] as num?)?.toDouble() ?? 31.2,
        notes: (j['notes'] ?? '').toString(),
      );
}

class BhaComponent {
  final String id;
  final String name;
  final String category;
  final int qty;
  final double odIn;
  final double idIn;
  final double weightLbFt;
  final double lengthFt;
  final String connection;
  final double pressureDropPsi;

  const BhaComponent({
    required this.id,
    required this.name,
    required this.category,
    this.qty = 1,
    required this.odIn,
    required this.idIn,
    required this.weightLbFt,
    required this.lengthFt,
    this.connection = '',
    this.pressureDropPsi = 0.0,
  });

  BhaComponent copyWith({int? qty, double? lengthFt}) => BhaComponent(
        id: id,
        name: name,
        category: category,
        qty: qty ?? this.qty,
        odIn: odIn,
        idIn: idIn,
        weightLbFt: weightLbFt,
        lengthFt: lengthFt ?? this.lengthFt,
        connection: connection,
        pressureDropPsi: pressureDropPsi,
      );

  double get totalLengthFt => lengthFt * qty;
  double get airWeightKlb => (totalLengthFt * weightLbFt) / 1000.0;
  double buoyedWeightKlb(double mudWeightPpg) =>
      airWeightKlb * DrillingEquations.buoyancyFactor(mudWeightPpg);

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'qty': qty,
        'odIn': odIn,
        'idIn': idIn,
        'weightLbFt': weightLbFt,
        'lengthFt': lengthFt,
        'connection': connection,
        'pressureDropPsi': pressureDropPsi,
      };

  factory BhaComponent.fromJson(Map<String, dynamic> j) => BhaComponent(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        category: (j['category'] ?? 'DC').toString(),
        qty: (j['qty'] as num?)?.toInt() ?? 1,
        odIn: (j['odIn'] as num?)?.toDouble() ?? 6.5,
        idIn: (j['idIn'] as num?)?.toDouble() ?? 2.813,
        weightLbFt: (j['weightLbFt'] as num?)?.toDouble() ?? 91.6,
        lengthFt: (j['lengthFt'] as num?)?.toDouble() ?? 30.5,
        connection: (j['connection'] ?? '').toString(),
        pressureDropPsi: (j['pressureDropPsi'] as num?)?.toDouble() ?? 0.0,
      );
}

class SurveyStation {
  final double mdFt;
  final double incDeg;
  final double aziDeg;

  const SurveyStation({
    required this.mdFt,
    required this.incDeg,
    required this.aziDeg,
  });

  Map<String, dynamic> toJson() => {'mdFt': mdFt, 'incDeg': incDeg, 'aziDeg': aziDeg};

  factory SurveyStation.fromJson(Map<String, dynamic> j) => SurveyStation(
        mdFt: (j['mdFt'] as num?)?.toDouble() ?? 0.0,
        incDeg: (j['incDeg'] as num?)?.toDouble() ?? 0.0,
        aziDeg: (j['aziDeg'] as num?)?.toDouble() ?? 0.0,
      );
}

class TripEntry {
  final int standNo;
  final String direction; // POOH | RIH
  final double expectedCumBbl;
  final double measuredCumBbl;
  final DateTime timestamp;
  final String notes;

  const TripEntry({
    required this.standNo,
    required this.direction,
    required this.expectedCumBbl,
    required this.measuredCumBbl,
    required this.timestamp,
    this.notes = '',
  });

  double get diffBbl => measuredCumBbl - expectedCumBbl;

  Map<String, dynamic> toJson() => {
        'standNo': standNo,
        'direction': direction,
        'expectedCumBbl': expectedCumBbl,
        'measuredCumBbl': measuredCumBbl,
        'timestamp': timestamp.toIso8601String(),
        'notes': notes,
      };

  factory TripEntry.fromJson(Map<String, dynamic> j) => TripEntry(
        standNo: (j['standNo'] as num?)?.toInt() ?? 1,
        direction: (j['direction'] ?? 'POOH').toString(),
        expectedCumBbl: (j['expectedCumBbl'] as num?)?.toDouble() ?? 0.0,
        measuredCumBbl: (j['measuredCumBbl'] as num?)?.toDouble() ?? 0.0,
        timestamp: DateTime.tryParse(j['timestamp']?.toString() ?? '') ?? DateTime.now(),
        notes: (j['notes'] ?? '').toString(),
      );
}

class TripReasonRecord {
  final DateTime timestamp;
  final double depthFt;
  final String reason;

  const TripReasonRecord({
    required this.timestamp,
    required this.depthFt,
    required this.reason,
  });

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toIso8601String(),
        'depthFt': depthFt,
        'reason': reason,
      };

  factory TripReasonRecord.fromJson(Map<String, dynamic> j) => TripReasonRecord(
        timestamp: DateTime.tryParse(j['timestamp']?.toString() ?? '') ?? DateTime.now(),
        depthFt: (j['depthFt'] as num?)?.toDouble() ?? 0.0,
        reason: (j['reason'] ?? '').toString(),
      );
}

class PumpLogEntry {
  final DateTime startTime;
  final DateTime endTime;
  final double spm;
  final double strokes;
  final double volumeBbl;
  final double cumVolumeBbl;

  const PumpLogEntry({
    required this.startTime,
    required this.endTime,
    required this.spm,
    required this.strokes,
    required this.volumeBbl,
    required this.cumVolumeBbl,
  });

  Duration get duration => endTime.difference(startTime);

  Map<String, dynamic> toJson() => {
        'startTime': startTime.toIso8601String(),
        'endTime': endTime.toIso8601String(),
        'spm': spm,
        'strokes': strokes,
        'volumeBbl': volumeBbl,
        'cumVolumeBbl': cumVolumeBbl,
      };

  factory PumpLogEntry.fromJson(Map<String, dynamic> j) => PumpLogEntry(
        startTime: DateTime.tryParse(j['startTime']?.toString() ?? '') ?? DateTime.now(),
        endTime: DateTime.tryParse(j['endTime']?.toString() ?? '') ?? DateTime.now(),
        spm: (j['spm'] as num?)?.toDouble() ?? 0,
        strokes: (j['strokes'] as num?)?.toDouble() ?? 0,
        volumeBbl: (j['volumeBbl'] as num?)?.toDouble() ?? 0,
        cumVolumeBbl: (j['cumVolumeBbl'] as num?)?.toDouble() ?? 0,
      );
}

class JournalEntry {
  final String id;
  final DateTime timestamp;
  final String shift; // Day | Night
  final String authorName;
  final String authorRole;
  final String category; // Drilling | Trip | Maintenance | Safety | Handover
  final double depthFt;
  final String summary;

  const JournalEntry({
    required this.id,
    required this.timestamp,
    required this.shift,
    required this.authorName,
    required this.authorRole,
    required this.category,
    required this.depthFt,
    required this.summary,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'shift': shift,
        'authorName': authorName,
        'authorRole': authorRole,
        'category': category,
        'depthFt': depthFt,
        'summary': summary,
      };

  factory JournalEntry.fromJson(Map<String, dynamic> j) => JournalEntry(
        id: (j['id'] ?? '').toString(),
        timestamp: DateTime.tryParse(j['timestamp']?.toString() ?? '') ?? DateTime.now(),
        shift: (j['shift'] ?? 'Day').toString(),
        authorName: (j['authorName'] ?? '').toString(),
        authorRole: (j['authorRole'] ?? 'driller').toString(),
        category: (j['category'] ?? 'Drilling').toString(),
        depthFt: (j['depthFt'] as num?)?.toDouble() ?? 0,
        summary: (j['summary'] ?? '').toString(),
      );
}

class AlertLimits {
  final double maxPitGainBbl;
  final double maxHookLoadDevKlb;
  final double maxSppDevPct;
  final double minAvFtMin;
  final double maxAvFtMin;
  final double maxPumpSpm;
  final double tripToleranceBbl;
  final double shoeProximityFt;
  final double bottomProximityFt;
  final int maxStillMinutes;
  final int flowCheckIntervalMin;
  final bool soundEnabled;
  final bool vibrationEnabled;
  final Map<String, bool> enabledRules;

  static const Map<String, bool> defaultRules = {
    'flow': true,
    'pit': true,
    'hl': true,
    'spp': true,
    'still': true,
    'fc_due': true,
    'trip_fill': true,
    'shoe_prox': true,
    'bottom_prox': true,
    'pump_max': true,
    'twob': true,
    'tg': true,
    'av_min': true,
    'av_max': true,
  };

  const AlertLimits({
    this.maxPitGainBbl = 5.0,
    this.maxHookLoadDevKlb = 15.0,
    this.maxSppDevPct = 10.0,
    this.minAvFtMin = 90.0,
    this.maxAvFtMin = 240.0,
    this.maxPumpSpm = 120.0,
    this.tripToleranceBbl = 1.5,
    this.shoeProximityFt = 100.0,
    this.bottomProximityFt = 60.0,
    this.maxStillMinutes = 10,
    this.flowCheckIntervalMin = 30,
    this.soundEnabled = true,
    this.vibrationEnabled = true,
    this.enabledRules = defaultRules,
  });

  bool isRuleOn(String key) => enabledRules[key] ?? true;

  AlertLimits copyWith({
    double? maxPitGainBbl,
    double? maxHookLoadDevKlb,
    double? maxSppDevPct,
    double? minAvFtMin,
    double? maxAvFtMin,
    double? maxPumpSpm,
    double? tripToleranceBbl,
    double? shoeProximityFt,
    double? bottomProximityFt,
    int? maxStillMinutes,
    int? flowCheckIntervalMin,
    bool? soundEnabled,
    bool? vibrationEnabled,
    Map<String, bool>? enabledRules,
  }) =>
      AlertLimits(
        maxPitGainBbl: maxPitGainBbl ?? this.maxPitGainBbl,
        maxHookLoadDevKlb: maxHookLoadDevKlb ?? this.maxHookLoadDevKlb,
        maxSppDevPct: maxSppDevPct ?? this.maxSppDevPct,
        minAvFtMin: minAvFtMin ?? this.minAvFtMin,
        maxAvFtMin: maxAvFtMin ?? this.maxAvFtMin,
        maxPumpSpm: maxPumpSpm ?? this.maxPumpSpm,
        tripToleranceBbl: tripToleranceBbl ?? this.tripToleranceBbl,
        shoeProximityFt: shoeProximityFt ?? this.shoeProximityFt,
        bottomProximityFt: bottomProximityFt ?? this.bottomProximityFt,
        maxStillMinutes: maxStillMinutes ?? this.maxStillMinutes,
        flowCheckIntervalMin: flowCheckIntervalMin ?? this.flowCheckIntervalMin,
        soundEnabled: soundEnabled ?? this.soundEnabled,
        vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
        enabledRules: enabledRules ?? this.enabledRules,
      );

  Map<String, dynamic> toJson() => {
        'maxPitGainBbl': maxPitGainBbl,
        'maxHookLoadDevKlb': maxHookLoadDevKlb,
        'maxSppDevPct': maxSppDevPct,
        'minAvFtMin': minAvFtMin,
        'maxAvFtMin': maxAvFtMin,
        'maxPumpSpm': maxPumpSpm,
        'tripToleranceBbl': tripToleranceBbl,
        'shoeProximityFt': shoeProximityFt,
        'bottomProximityFt': bottomProximityFt,
        'maxStillMinutes': maxStillMinutes,
        'flowCheckIntervalMin': flowCheckIntervalMin,
        'soundEnabled': soundEnabled,
        'vibrationEnabled': vibrationEnabled,
        'enabledRules': enabledRules,
      };

  factory AlertLimits.fromJson(Map<String, dynamic> j) => AlertLimits(
        maxPitGainBbl: (j['maxPitGainBbl'] as num?)?.toDouble() ?? 5.0,
        maxHookLoadDevKlb: (j['maxHookLoadDevKlb'] as num?)?.toDouble() ?? 15.0,
        maxSppDevPct: (j['maxSppDevPct'] as num?)?.toDouble() ?? 10.0,
        minAvFtMin: (j['minAvFtMin'] as num?)?.toDouble() ?? 90.0,
        maxAvFtMin: (j['maxAvFtMin'] as num?)?.toDouble() ?? 240.0,
        maxPumpSpm: (j['maxPumpSpm'] as num?)?.toDouble() ?? 120.0,
        tripToleranceBbl: (j['tripToleranceBbl'] as num?)?.toDouble() ?? 1.5,
        shoeProximityFt: (j['shoeProximityFt'] as num?)?.toDouble() ?? 100.0,
        bottomProximityFt: (j['bottomProximityFt'] as num?)?.toDouble() ?? 60.0,
        maxStillMinutes: (j['maxStillMinutes'] as num?)?.toInt() ?? 10,
        flowCheckIntervalMin: (j['flowCheckIntervalMin'] as num?)?.toInt() ?? 30,
        soundEnabled: (j['soundEnabled'] as bool?) ?? true,
        vibrationEnabled: (j['vibrationEnabled'] as bool?) ?? true,
        enabledRules: j['enabledRules'] is Map
            ? Map<String, bool>.from(
                (j['enabledRules'] as Map).map((k, v) => MapEntry(k.toString(), v == true)),
              )
            : defaultRules,
      );
}

class RigModel {
  final String id;
  final String name;
  final String fieldName;
  final String contractor;
  final String status; // active | standby | moving
  final DateTime updatedAt;

  const RigModel({
    required this.id,
    required this.name,
    required this.fieldName,
    this.contractor = 'NWD',
    this.status = 'active',
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'fieldName': fieldName,
        'contractor': contractor,
        'status': status,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory RigModel.fromJson(Map<String, dynamic> j) => RigModel(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? 'Rig').toString(),
        fieldName: (j['fieldName'] ?? '').toString(),
        contractor: (j['contractor'] ?? 'NWD').toString(),
        status: (j['status'] ?? 'active').toString(),
        updatedAt: DateTime.tryParse(j['updatedAt']?.toString() ?? '') ?? DateTime.now(),
      );
}

class WellModel {
  final String id;
  final String rigId;
  final String name;
  final String fieldName;
  final String currentOperation; // Drilling | Circulating | POOH | RIH | Standby
  final double targetDepthFt;
  final double holeDepthFt;
  final double casingShoeFt;
  final double currentBitDepthFt;
  final double tvdFt;
  final int standsOut;
  final double standLengthFt;
  final double holeSizeIn;
  final double washoutPct;
  final String washoutMode; // vol | dia
  final double casingIdIn;
  final double dpOdIn;
  final double dpIdIn;
  final double dpWeightLbFt;
  final String dpGrade;
  final double mudWeightPpg;
  final double pvCp;
  final double ypLbf100;
  final double funnelVisSec;
  final String pumpType; // Triplex | Duplex
  final double linerIn;
  final double strokeIn;
  final double pumpEffPct;
  final double spm;
  final List<double> bitNozzles32;
  final double motorPressureDropPsi;
  final double surfaceRpm;
  final double motorRevPerGal;
  final double sppCorrectionPct;
  // Supervisor Driller Rig System settings
  final String rigSystem; // Top Drive | Kelly
  final double blockWeightKlb;
  final double topDriveWeightKlb;
  final double kellyWeightKlb;
  final double hookLoadOffsetKlb;
  final double targetWobKlb;
  final double actualWobKlb;
  final double actualPitVolBbl;
  final double baselinePitVolBbl;
  final int bitRunNo;
  final bool isApprovedLocked;
  final String? approvedBy;
  final DateTime updatedAt;
  final List<TallyJoint> tally;
  final List<BhaComponent> bha;
  final List<TripEntry> tripSheet;
  final List<TripReasonRecord> tripLog;
  final List<PumpLogEntry> pumpLogs;
  final List<JournalEntry> journal;
  final List<SurveyStation> surveyStations;
  final AlertLimits alertLimits;

  const WellModel({
    required this.id,
    required this.rigId,
    required this.name,
    required this.fieldName,
    this.currentOperation = 'Drilling',
    this.targetDepthFt = 10500,
    this.holeDepthFt = 8420,
    this.casingShoeFt = 5200,
    this.currentBitDepthFt = 8420,
    this.tvdFt = 8350,
    this.standsOut = 0,
    this.standLengthFt = 93.0,
    this.holeSizeIn = 8.5,
    this.washoutPct = 5.0,
    this.washoutMode = 'vol',
    this.casingIdIn = 8.681,
    this.dpOdIn = 5.0,
    this.dpIdIn = 4.276,
    this.dpWeightLbFt = 19.5,
    this.dpGrade = 'G-105',
    this.mudWeightPpg = 10.8,
    this.pvCp = 18.0,
    this.ypLbf100 = 14.0,
    this.funnelVisSec = 46.0,
    this.pumpType = 'Triplex',
    this.linerIn = 6.0,
    this.strokeIn = 12.0,
    this.pumpEffPct = 95.0,
    this.spm = 75.0,
    this.bitNozzles32 = const [13, 13, 13],
    this.motorPressureDropPsi = 220.0,
    this.surfaceRpm = 60.0,
    this.motorRevPerGal = 0.28,
    this.sppCorrectionPct = 100.0,
    this.rigSystem = 'Top Drive',
    this.blockWeightKlb = 30.0,
    this.topDriveWeightKlb = 18.0,
    this.kellyWeightKlb = 6.0,
    this.hookLoadOffsetKlb = 0.0,
    this.targetWobKlb = 25.0,
    this.actualWobKlb = 22.0,
    this.actualPitVolBbl = 420.0,
    this.baselinePitVolBbl = 420.0,
    this.bitRunNo = 1,
    this.isApprovedLocked = false,
    this.approvedBy,
    required this.updatedAt,
    this.tally = const [],
    this.bha = const [],
    this.tripSheet = const [],
    this.tripLog = const [],
    this.pumpLogs = const [],
    this.journal = const [],
    this.surveyStations = const [
      SurveyStation(mdFt: 0, incDeg: 0, aziDeg: 0),
      SurveyStation(mdFt: 3000, incDeg: 0, aziDeg: 0),
      SurveyStation(mdFt: 5200, incDeg: 8.5, aziDeg: 115),
      SurveyStation(mdFt: 8420, incDeg: 14.0, aziDeg: 120),
    ],
    this.alertLimits = const AlertLimits(),
  });

  // Computed Engineering Properties
  double get bhaLengthFt => bha.fold(0.0, (s, c) => s + c.totalLengthFt);
  double get bhaAirWeightKlb => bha.fold(0.0, (s, c) => s + c.airWeightKlb);
  double get maxBhaOdIn => bha.isEmpty ? dpOdIn : bha.map((c) => c.odIn).reduce((a, b) => a > b ? a : b);
  double get tallyLengthFt => tally.fold(0.0, (s, j) => s + j.lengthFt);
  double get totalStringLengthFt => bhaLengthFt + tallyLengthFt;
  double get dpLengthInHoleFt => (currentBitDepthFt - bhaLengthFt).clamp(0.0, currentBitDepthFt);
  double get dpAirWeightKlb => (dpLengthInHoleFt * dpWeightLbFt) / 1000.0;
  double get totalAirWeightKlb => bhaAirWeightKlb + dpAirWeightKlb;
  double get buoyancyFactor => DrillingEquations.buoyancyFactor(mudWeightPpg);
  double get buoyedStringWeightKlb => totalAirWeightKlb * buoyancyFactor;
  double get travelingHardwareKlb =>
      blockWeightKlb + (rigSystem == 'Top Drive' ? topDriveWeightKlb : kellyWeightKlb);
  double get estimatedHookLoadKlb => buoyedStringWeightKlb + travelingHardwareKlb + hookLoadOffsetKlb;
  double get pitDiffBbl => actualPitVolBbl - baselinePitVolBbl;
  double get remainingStandsToTd =>
      standLengthFt > 0 ? ((targetDepthFt - holeDepthFt).clamp(0.0, double.infinity) / standLengthFt) : 0.0;

  double get pumpOutputBblPerStk => pumpType == 'Duplex'
      ? DrillingEquations.duplexPumpOutputBblPerStk(
          linerIdIn: linerIn,
          rodOdIn: 2.5,
          strokeLengthIn: strokeIn,
          efficiencyPercent: pumpEffPct,
        )
      : DrillingEquations.triplexPumpOutputBblPerStk(
          linerIdIn: linerIn,
          strokeLengthIn: strokeIn,
          efficiencyPercent: pumpEffPct,
        );

  double get flowRateGpm => DrillingEquations.flowRateGpm(pumpOutputBblPerStk: pumpOutputBblPerStk, spm: spm);
  double get totalBitRpm => surfaceRpm + (motorRevPerGal * flowRateGpm);

  double get dpCapacityBblPerFt => DrillingEquations.capacityBblPerFt(dpIdIn);
  double get openHoleAnnCapBblPerFt => DrillingEquations.annularCapacityWithWashout(
        holeIdIn: holeSizeIn,
        pipeOdIn: dpOdIn,
        washoutPercent: washoutPct,
        washoutMode: washoutMode,
      );
  double get casedAnnCapBblPerFt => DrillingEquations.annularCapacityBblPerFt(casingIdIn, dpOdIn);

  double get stringVolumeBbl =>
      (dpLengthInHoleFt * dpCapacityBblPerFt) +
      bha.fold(0.0, (s, c) => s + c.totalLengthFt * DrillingEquations.capacityBblPerFt(c.idIn));

  double get annularVolumeBbl {
    final casedLen = casingShoeFt.clamp(0.0, currentBitDepthFt);
    final openLen = (currentBitDepthFt - casedLen).clamp(0.0, currentBitDepthFt);
    return (casedLen * casedAnnCapBblPerFt) + (openLen * openHoleAnnCapBblPerFt);
  }

  double get surfaceToBitStrokes => DrillingEquations.strokesForVolume(stringVolumeBbl, pumpOutputBblPerStk);
  double get bottomsUpStrokes => DrillingEquations.strokesForVolume(annularVolumeBbl, pumpOutputBblPerStk);
  double get totalCircStrokes => surfaceToBitStrokes + bottomsUpStrokes;

  double get annularVelocityFtMin => DrillingEquations.annularVelocityFtPerMin(
        flowRateGpm: flowRateGpm,
        holeIdIn: holeSizeIn,
        pipeOdIn: dpOdIn,
      );

  double get tfaSqIn => DrillingEquations.totalFlowAreaSqIn(bitNozzles32);
  double get bitPressureDropPsi => DrillingEquations.bitPressureDropPsi(
        flowRateGpm: flowRateGpm,
        mudWeightPpg: mudWeightPpg,
        tfaSqIn: tfaSqIn,
      );

  SppBreakdownResult get sppBreakdown => DrillingEquations.calculateSppBreakdown(
        flowRateGpm: flowRateGpm,
        mudWeightPpg: mudWeightPpg,
        pvCp: pvCp,
        ypLbf100SqFt: ypLbf100,
        dpIdIn: dpIdIn,
        dpOdIn: dpOdIn,
        holeIdIn: holeSizeIn,
        depthFt: currentBitDepthFt,
        tfaSqIn: tfaSqIn,
        motorPressureDropPsi: motorPressureDropPsi,
        correctionFactorPct: sppCorrectionPct,
      );

  FlowAdvisorResult get flowAdvisor => DrillingEquations.calculateFlowAdvisor(
        holeIdIn: holeSizeIn,
        casingIdIn: casingIdIn,
        dpOdIn: dpOdIn,
        maxBhaOdIn: maxBhaOdIn,
        pumpOutputBblPerStk: pumpOutputBblPerStk,
        currentGpm: flowRateGpm,
        avMinFtMin: alertLimits.minAvFtMin,
        avMaxFtMin: alertLimits.maxAvFtMin,
        hasMudMotor: bha.any((c) => c.category == 'Motor'),
      );

  double get annularPressureLossPsi => sppBreakdown.annularLossPsi;
  double get ecdPpg => DrillingEquations.ecdPpg(
        mudWeightPpg: mudWeightPpg,
        annularPressureLossPsi: annularPressureLossPsi,
        tvdFt: tvdFt,
      );
  double get hydrostaticPressurePsi => DrillingEquations.hydrostaticPressurePsi(mudWeightPpg, tvdFt);

  List<CumulativeSurveyRow> get cumulativeTrajectory => DrillingEquations.computeCumulativeTrajectory(
        surveyStations.map((s) => (s.mdFt, s.incDeg, s.aziDeg)).toList(),
      );

  WellModel copyWith({
    String? name,
    String? fieldName,
    String? currentOperation,
    double? targetDepthFt,
    double? holeDepthFt,
    double? casingShoeFt,
    double? currentBitDepthFt,
    double? tvdFt,
    int? standsOut,
    double? standLengthFt,
    double? holeSizeIn,
    double? washoutPct,
    String? washoutMode,
    double? casingIdIn,
    double? dpOdIn,
    double? dpIdIn,
    double? dpWeightLbFt,
    String? dpGrade,
    double? mudWeightPpg,
    double? pvCp,
    double? ypLbf100,
    double? funnelVisSec,
    String? pumpType,
    double? linerIn,
    double? strokeIn,
    double? pumpEffPct,
    double? spm,
    List<double>? bitNozzles32,
    double? motorPressureDropPsi,
    double? surfaceRpm,
    double? motorRevPerGal,
    double? sppCorrectionPct,
    String? rigSystem,
    double? blockWeightKlb,
    double? topDriveWeightKlb,
    double? kellyWeightKlb,
    double? hookLoadOffsetKlb,
    double? targetWobKlb,
    double? actualWobKlb,
    double? actualPitVolBbl,
    double? baselinePitVolBbl,
    int? bitRunNo,
    bool? isApprovedLocked,
    String? approvedBy,
    DateTime? updatedAt,
    List<TallyJoint>? tally,
    List<BhaComponent>? bha,
    List<TripEntry>? tripSheet,
    List<TripReasonRecord>? tripLog,
    List<PumpLogEntry>? pumpLogs,
    List<JournalEntry>? journal,
    List<SurveyStation>? surveyStations,
    AlertLimits? alertLimits,
  }) {
    return WellModel(
      id: id,
      rigId: rigId,
      name: name ?? this.name,
      fieldName: fieldName ?? this.fieldName,
      currentOperation: currentOperation ?? this.currentOperation,
      targetDepthFt: targetDepthFt ?? this.targetDepthFt,
      holeDepthFt: holeDepthFt ?? this.holeDepthFt,
      casingShoeFt: casingShoeFt ?? this.casingShoeFt,
      currentBitDepthFt: currentBitDepthFt ?? this.currentBitDepthFt,
      tvdFt: tvdFt ?? this.tvdFt,
      standsOut: standsOut ?? this.standsOut,
      standLengthFt: standLengthFt ?? this.standLengthFt,
      holeSizeIn: holeSizeIn ?? this.holeSizeIn,
      washoutPct: washoutPct ?? this.washoutPct,
      washoutMode: washoutMode ?? this.washoutMode,
      casingIdIn: casingIdIn ?? this.casingIdIn,
      dpOdIn: dpOdIn ?? this.dpOdIn,
      dpIdIn: dpIdIn ?? this.dpIdIn,
      dpWeightLbFt: dpWeightLbFt ?? this.dpWeightLbFt,
      dpGrade: dpGrade ?? this.dpGrade,
      mudWeightPpg: mudWeightPpg ?? this.mudWeightPpg,
      pvCp: pvCp ?? this.pvCp,
      ypLbf100: ypLbf100 ?? this.ypLbf100,
      funnelVisSec: funnelVisSec ?? this.funnelVisSec,
      pumpType: pumpType ?? this.pumpType,
      linerIn: linerIn ?? this.linerIn,
      strokeIn: strokeIn ?? this.strokeIn,
      pumpEffPct: pumpEffPct ?? this.pumpEffPct,
      spm: spm ?? this.spm,
      bitNozzles32: bitNozzles32 ?? this.bitNozzles32,
      motorPressureDropPsi: motorPressureDropPsi ?? this.motorPressureDropPsi,
      surfaceRpm: surfaceRpm ?? this.surfaceRpm,
      motorRevPerGal: motorRevPerGal ?? this.motorRevPerGal,
      sppCorrectionPct: sppCorrectionPct ?? this.sppCorrectionPct,
      rigSystem: rigSystem ?? this.rigSystem,
      blockWeightKlb: blockWeightKlb ?? this.blockWeightKlb,
      topDriveWeightKlb: topDriveWeightKlb ?? this.topDriveWeightKlb,
      kellyWeightKlb: kellyWeightKlb ?? this.kellyWeightKlb,
      hookLoadOffsetKlb: hookLoadOffsetKlb ?? this.hookLoadOffsetKlb,
      targetWobKlb: targetWobKlb ?? this.targetWobKlb,
      actualWobKlb: actualWobKlb ?? this.actualWobKlb,
      actualPitVolBbl: actualPitVolBbl ?? this.actualPitVolBbl,
      baselinePitVolBbl: baselinePitVolBbl ?? this.baselinePitVolBbl,
      bitRunNo: bitRunNo ?? this.bitRunNo,
      isApprovedLocked: isApprovedLocked ?? this.isApprovedLocked,
      approvedBy: approvedBy ?? this.approvedBy,
      updatedAt: updatedAt ?? DateTime.now(),
      tally: tally ?? this.tally,
      bha: bha ?? this.bha,
      tripSheet: tripSheet ?? this.tripSheet,
      tripLog: tripLog ?? this.tripLog,
      pumpLogs: pumpLogs ?? this.pumpLogs,
      journal: journal ?? this.journal,
      surveyStations: surveyStations ?? this.surveyStations,
      alertLimits: alertLimits ?? this.alertLimits,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'rigId': rigId,
        'name': name,
        'fieldName': fieldName,
        'currentOperation': currentOperation,
        'targetDepthFt': targetDepthFt,
        'holeDepthFt': holeDepthFt,
        'casingShoeFt': casingShoeFt,
        'currentBitDepthFt': currentBitDepthFt,
        'tvdFt': tvdFt,
        'standsOut': standsOut,
        'standLengthFt': standLengthFt,
        'holeSizeIn': holeSizeIn,
        'washoutPct': washoutPct,
        'washoutMode': washoutMode,
        'casingIdIn': casingIdIn,
        'dpOdIn': dpOdIn,
        'dpIdIn': dpIdIn,
        'dpWeightLbFt': dpWeightLbFt,
        'dpGrade': dpGrade,
        'mudWeightPpg': mudWeightPpg,
        'pvCp': pvCp,
        'ypLbf100': ypLbf100,
        'funnelVisSec': funnelVisSec,
        'pumpType': pumpType,
        'linerIn': linerIn,
        'strokeIn': strokeIn,
        'pumpEffPct': pumpEffPct,
        'spm': spm,
        'bitNozzles32': bitNozzles32,
        'motorPressureDropPsi': motorPressureDropPsi,
        'surfaceRpm': surfaceRpm,
        'motorRevPerGal': motorRevPerGal,
        'sppCorrectionPct': sppCorrectionPct,
        'rigSystem': rigSystem,
        'blockWeightKlb': blockWeightKlb,
        'topDriveWeightKlb': topDriveWeightKlb,
        'kellyWeightKlb': kellyWeightKlb,
        'hookLoadOffsetKlb': hookLoadOffsetKlb,
        'targetWobKlb': targetWobKlb,
        'actualWobKlb': actualWobKlb,
        'actualPitVolBbl': actualPitVolBbl,
        'baselinePitVolBbl': baselinePitVolBbl,
        'bitRunNo': bitRunNo,
        'isApprovedLocked': isApprovedLocked,
        'approvedBy': approvedBy,
        'updatedAt': updatedAt.toIso8601String(),
        'tally': tally.map((e) => e.toJson()).toList(),
        'bha': bha.map((e) => e.toJson()).toList(),
        'tripSheet': tripSheet.map((e) => e.toJson()).toList(),
        'tripLog': tripLog.map((e) => e.toJson()).toList(),
        'pumpLogs': pumpLogs.map((e) => e.toJson()).toList(),
        'journal': journal.map((e) => e.toJson()).toList(),
        'surveyStations': surveyStations.map((e) => e.toJson()).toList(),
        'alertLimits': alertLimits.toJson(),
      };

  factory WellModel.fromJson(Map<String, dynamic> j) => WellModel(
        id: (j['id'] ?? '').toString(),
        rigId: (j['rigId'] ?? '').toString(),
        name: (j['name'] ?? 'Well-01').toString(),
        fieldName: (j['fieldName'] ?? '').toString(),
        currentOperation: (j['currentOperation'] ?? 'Drilling').toString(),
        targetDepthFt: (j['targetDepthFt'] as num?)?.toDouble() ?? 10500,
        holeDepthFt: (j['holeDepthFt'] as num?)?.toDouble() ?? 8420,
        casingShoeFt: (j['casingShoeFt'] as num?)?.toDouble() ?? 5200,
        currentBitDepthFt: (j['currentBitDepthFt'] as num?)?.toDouble() ?? 8420,
        tvdFt: (j['tvdFt'] as num?)?.toDouble() ?? 8350,
        standsOut: (j['standsOut'] as num?)?.toInt() ?? 0,
        standLengthFt: (j['standLengthFt'] as num?)?.toDouble() ?? 93.0,
        holeSizeIn: (j['holeSizeIn'] as num?)?.toDouble() ?? 8.5,
        washoutPct: (j['washoutPct'] as num?)?.toDouble() ?? 5.0,
        washoutMode: (j['washoutMode'] ?? 'vol').toString(),
        casingIdIn: (j['casingIdIn'] as num?)?.toDouble() ?? 8.681,
        dpOdIn: (j['dpOdIn'] as num?)?.toDouble() ?? 5.0,
        dpIdIn: (j['dpIdIn'] as num?)?.toDouble() ?? 4.276,
        dpWeightLbFt: (j['dpWeightLbFt'] as num?)?.toDouble() ?? 19.5,
        dpGrade: (j['dpGrade'] ?? 'G-105').toString(),
        mudWeightPpg: (j['mudWeightPpg'] as num?)?.toDouble() ?? 10.8,
        pvCp: (j['pvCp'] as num?)?.toDouble() ?? 18.0,
        ypLbf100: (j['ypLbf100'] as num?)?.toDouble() ?? 14.0,
        funnelVisSec: (j['funnelVisSec'] as num?)?.toDouble() ?? 46.0,
        pumpType: (j['pumpType'] ?? 'Triplex').toString(),
        linerIn: (j['linerIn'] as num?)?.toDouble() ?? 6.0,
        strokeIn: (j['strokeIn'] as num?)?.toDouble() ?? 12.0,
        pumpEffPct: (j['pumpEffPct'] as num?)?.toDouble() ?? 95.0,
        spm: (j['spm'] as num?)?.toDouble() ?? 75.0,
        bitNozzles32: (j['bitNozzles32'] as List<dynamic>? ?? const [13, 13, 13])
            .map((e) => (e as num).toDouble())
            .toList(),
        motorPressureDropPsi: (j['motorPressureDropPsi'] as num?)?.toDouble() ?? 220.0,
        surfaceRpm: (j['surfaceRpm'] as num?)?.toDouble() ?? 60.0,
        motorRevPerGal: (j['motorRevPerGal'] as num?)?.toDouble() ?? 0.28,
        sppCorrectionPct: (j['sppCorrectionPct'] as num?)?.toDouble() ?? 100.0,
        rigSystem: (j['rigSystem'] ?? 'Top Drive').toString(),
        blockWeightKlb: (j['blockWeightKlb'] as num?)?.toDouble() ?? 30.0,
        topDriveWeightKlb: (j['topDriveWeightKlb'] as num?)?.toDouble() ?? 18.0,
        kellyWeightKlb: (j['kellyWeightKlb'] as num?)?.toDouble() ?? 6.0,
        hookLoadOffsetKlb: (j['hookLoadOffsetKlb'] as num?)?.toDouble() ?? 0.0,
        targetWobKlb: (j['targetWobKlb'] as num?)?.toDouble() ?? 25.0,
        actualWobKlb: (j['actualWobKlb'] as num?)?.toDouble() ?? 22.0,
        actualPitVolBbl: (j['actualPitVolBbl'] as num?)?.toDouble() ?? 420.0,
        baselinePitVolBbl: (j['baselinePitVolBbl'] as num?)?.toDouble() ?? 420.0,
        bitRunNo: (j['bitRunNo'] as num?)?.toInt() ?? 1,
        isApprovedLocked: (j['isApprovedLocked'] as bool?) ?? false,
        approvedBy: j['approvedBy']?.toString(),
        updatedAt: DateTime.tryParse(j['updatedAt']?.toString() ?? '') ?? DateTime.now(),
        tally: (j['tally'] as List<dynamic>? ?? const [])
            .map((e) => TallyJoint.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        bha: (j['bha'] as List<dynamic>? ?? const [])
            .map((e) => BhaComponent.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        tripSheet: (j['tripSheet'] as List<dynamic>? ?? const [])
            .map((e) => TripEntry.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        tripLog: (j['tripLog'] as List<dynamic>? ?? const [])
            .map((e) => TripReasonRecord.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        pumpLogs: (j['pumpLogs'] as List<dynamic>? ?? const [])
            .map((e) => PumpLogEntry.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        journal: (j['journal'] as List<dynamic>? ?? const [])
            .map((e) => JournalEntry.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        surveyStations: (j['surveyStations'] as List<dynamic>? ?? const [])
                .isEmpty
            ? const [
                SurveyStation(mdFt: 0, incDeg: 0, aziDeg: 0),
                SurveyStation(mdFt: 3000, incDeg: 0, aziDeg: 0),
                SurveyStation(mdFt: 5200, incDeg: 8.5, aziDeg: 115),
                SurveyStation(mdFt: 8420, incDeg: 14.0, aziDeg: 120),
              ]
            : (j['surveyStations'] as List<dynamic>)
                .map((e) => SurveyStation.fromJson(Map<String, dynamic>.from(e as Map)))
                .toList(),
        alertLimits: j['alertLimits'] is Map
            ? AlertLimits.fromJson(Map<String, dynamic>.from(j['alertLimits'] as Map))
            : const AlertLimits(),
      );

  static WellModel sample({required String id, required String rigId, String name = 'NWD-42A'}) {
    return WellModel(
      id: id,
      rigId: rigId,
      name: name,
      fieldName: 'North Field',
      updatedAt: DateTime.now(),
      bha: const [
        BhaComponent(id: 'b1', name: '8 1/2" PDC Bit', category: 'Bit', qty: 1, odIn: 8.5, idIn: 2.5, weightLbFt: 120, lengthFt: 1.0, connection: '4 1/2 Reg'),
        BhaComponent(id: 'b2', name: '6 3/4" Mud Motor', category: 'Motor', qty: 1, odIn: 6.75, idIn: 2.813, weightLbFt: 95, lengthFt: 28.5, connection: '4 1/2 IF', pressureDropPsi: 220),
        BhaComponent(id: 'b3', name: '8 1/2" Stabilizer', category: 'Stab', qty: 1, odIn: 8.5, idIn: 2.813, weightLbFt: 110, lengthFt: 5.5, connection: 'NC46'),
        BhaComponent(id: 'b4', name: 'MWD / LWD Collar', category: 'MWD', qty: 1, odIn: 6.75, idIn: 2.813, weightLbFt: 92, lengthFt: 31.0, connection: 'NC50'),
        BhaComponent(id: 'b5', name: '6 1/2" Drill Collar', category: 'DC', qty: 6, odIn: 6.5, idIn: 2.813, weightLbFt: 91.6, lengthFt: 30.5, connection: 'NC46'),
        BhaComponent(id: 'b6', name: '6 1/2" Drilling Jar', category: 'Jar', qty: 1, odIn: 6.5, idIn: 2.75, weightLbFt: 88, lengthFt: 32.0, connection: 'NC46'),
        BhaComponent(id: 'b7', name: '5" HWDP 49.3#', category: 'HWDP', qty: 15, odIn: 5.0, idIn: 3.0, weightLbFt: 49.3, lengthFt: 31.0, connection: 'NC50'),
      ],
      tally: List.generate(
        12,
        (i) => TallyJoint(
          id: 't_${i + 1}',
          standNo: (i ~/ 3) + 1,
          jointNo: i + 1,
          pipeName: '5" DP 19.50# (IFP B11)',
          odIn: 5.0,
          idIn: 4.276,
          weightLbFt: 19.5,
          lengthFt: 31.15 + ((i % 3) * 0.12),
        ),
      ),
      journal: [
        JournalEntry(
          id: 'j1',
          timestamp: DateTime.now().subtract(const Duration(hours: 2)),
          shift: 'Day',
          authorName: 'NWD Driller',
          authorRole: 'driller',
          category: 'Drilling',
          depthFt: 8420,
          summary: 'Drilling ahead 8-1/2" section, parameters stable, flow check static.',
        ),
      ],
    );
  }
}

class AuditLogEntry {
  final String id;
  final String actorUid;
  final String actorEmail;
  final String actorRole;
  final String action;
  final String targetPath;
  final String details;
  final DateTime timestamp;

  const AuditLogEntry({
    required this.id,
    required this.actorUid,
    required this.actorEmail,
    required this.actorRole,
    required this.action,
    required this.targetPath,
    required this.details,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'actorUid': actorUid,
        'actorEmail': actorEmail,
        'actorRole': actorRole,
        'action': action,
        'targetPath': targetPath,
        'details': details,
        'timestamp': timestamp.toIso8601String(),
      };

  factory AuditLogEntry.fromJson(Map<String, dynamic> j) => AuditLogEntry(
        id: (j['id'] ?? '').toString(),
        actorUid: (j['actorUid'] ?? '').toString(),
        actorEmail: (j['actorEmail'] ?? '').toString(),
        actorRole: (j['actorRole'] ?? '').toString(),
        action: (j['action'] ?? '').toString(),
        targetPath: (j['targetPath'] ?? '').toString(),
        details: (j['details'] ?? '').toString(),
        timestamp: DateTime.tryParse(j['timestamp']?.toString() ?? '') ?? DateTime.now(),
      );
}
