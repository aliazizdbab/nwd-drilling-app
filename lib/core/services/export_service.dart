import 'dart:io';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:nwd_drilling_app/core/models/drilling_models.dart';

/// Generates PDF drilling reports, Pump Logs PDF, Bilingual User Guide PDF,
/// Excel Pipe Tally workbooks, CSV/Tally parser, and WhatsApp handover summaries.
class ExportService {
  const ExportService._();

  static String buildWhatsAppHandover(RigModel rig, WellModel well, {String extraNote = '', String nextPlan = ''}) {
    final df = DateFormat('yyyy-MM-dd HH:mm');
    final buf = StringBuffer()
      ..writeln('*NWD Drilling Handover Summary*')
      ..writeln('Rig: ${rig.name} | Field: ${well.fieldName}')
      ..writeln('Well: ${well.name} | Bit Run #${well.bitRunNo} | Time: ${df.format(DateTime.now())}')
      ..writeln('Operation: ${well.currentOperation}')
      ..writeln('--------------------------------')
      ..writeln('Bit Depth: ${well.currentBitDepthFt.toStringAsFixed(1)} ft | Hole Depth: ${well.holeDepthFt.toStringAsFixed(1)} ft')
      ..writeln('TD: ${well.targetDepthFt.toStringAsFixed(1)} ft | Casing Shoe: ${well.casingShoeFt.toStringAsFixed(1)} ft | TVD: ${well.tvdFt.toStringAsFixed(1)} ft')
      ..writeln('BHA Length: ${well.bhaLengthFt.toStringAsFixed(1)} ft | Stands Out: ${well.standsOut}')
      ..writeln('--------------------------------')
      ..writeln('MW: ${well.mudWeightPpg.toStringAsFixed(2)} ppg | ECD: ${well.ecdPpg.toStringAsFixed(2)} ppg | Est SPP: ${well.sppBreakdown.totalSppPsi.toStringAsFixed(0)} psi')
      ..writeln('Flow: ${well.flowRateGpm.toStringAsFixed(1)} GPM (${well.spm.toStringAsFixed(0)} SPM) | AV: ${well.annularVelocityFtMin.toStringAsFixed(1)} ft/min')
      ..writeln('Bottoms-Up: ${well.bottomsUpStrokes.toStringAsFixed(0)} stk | Full Circ: ${well.totalCircStrokes.toStringAsFixed(0)} stk')
      ..writeln('Buoyed String Wt: ${well.buoyedStringWeightKlb.toStringAsFixed(1)} klb | Est HL: ${well.estimatedHookLoadKlb.toStringAsFixed(1)} klb')
      ..writeln('Status: ${well.isApprovedLocked ? "APPROVED & LOCKED" : "OPEN / ACTIVE"}');
    if (extraNote.trim().isNotEmpty) buf.writeln('\nNotes: ${extraNote.trim()}');
    if (nextPlan.trim().isNotEmpty) buf.writeln('Next Shift Plan: ${nextPlan.trim()}');
    return buf.toString();
  }

  static Future<void> printOrShareWellPdf(RigModel rig, WellModel well) async {
    final doc = pw.Document();
    final df = DateFormat('yyyy-MM-dd HH:mm');

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (ctx) => [
          pw.Header(
            level: 0,
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('NWD Drilling Operations Report',
                    style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                pw.Text(df.format(DateTime.now())),
              ],
            ),
          ),
          pw.Text('Rig: ${rig.name}  |  Field: ${well.fieldName}  |  Well: ${well.name}  |  Bit Run #${well.bitRunNo}'),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            headers: ['Parameter', 'Value', 'Parameter', 'Value'],
            data: [
              ['Current Op', well.currentOperation, 'Target Depth', '${well.targetDepthFt.toStringAsFixed(1)} ft'],
              ['Hole Depth', '${well.holeDepthFt.toStringAsFixed(1)} ft', 'Bit Depth', '${well.currentBitDepthFt.toStringAsFixed(1)} ft'],
              ['Casing Shoe', '${well.casingShoeFt.toStringAsFixed(1)} ft', 'TVD', '${well.tvdFt.toStringAsFixed(1)} ft'],
              ['Mud Weight', '${well.mudWeightPpg.toStringAsFixed(2)} ppg', 'ECD', '${well.ecdPpg.toStringAsFixed(2)} ppg'],
              ['Flow Rate', '${well.flowRateGpm.toStringAsFixed(1)} GPM', 'Annular Vel', '${well.annularVelocityFtMin.toStringAsFixed(1)} ft/min'],
              ['Est SPP', '${well.sppBreakdown.totalSppPsi.toStringAsFixed(0)} psi', 'Bit Drop', '${well.bitPressureDropPsi.toStringAsFixed(0)} psi'],
              ['Surface-Bit', '${well.surfaceToBitStrokes.toStringAsFixed(0)} stk', 'Bottoms-Up', '${well.bottomsUpStrokes.toStringAsFixed(0)} stk'],
              ['Buoyed Wt', '${well.buoyedStringWeightKlb.toStringAsFixed(1)} klb', 'Est Hook Load', '${well.estimatedHookLoadKlb.toStringAsFixed(1)} klb'],
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Text('BHA Summary (${well.bhaLengthFt.toStringAsFixed(1)} ft)',
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: ['Qty', 'Component', 'OD (in)', 'ID (in)', 'Wt (lb/ft)', 'Len (ft)'],
            data: well.bha
                .map((c) => [
                      '${c.qty}',
                      c.name,
                      c.odIn.toStringAsFixed(3),
                      c.idIn.toStringAsFixed(3),
                      c.weightLbFt.toStringAsFixed(1),
                      c.totalLengthFt.toStringAsFixed(2),
                    ])
                .toList(),
          ),
          pw.SizedBox(height: 24),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Prepared By: ___________________'),
              pw.Text('Toolpusher: ___________________'),
              pw.Text('Company Man: ___________________'),
            ],
          ),
        ],
      ),
    );

    await Printing.layoutPdf(onLayout: (_) async => doc.save());
  }

  static Future<void> printPumpLogPdf(RigModel rig, WellModel well) async {
    final doc = pw.Document();
    final df = DateFormat('HH:mm:ss');
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (_) => [
          pw.Header(level: 0, child: pw.Text('NWD Pumping & Strokes Log — ${rig.name} / ${well.name}')),
          pw.TableHelper.fromTextArray(
            headers: ['#', 'Start', 'End', 'Dur (min)', 'SPM', 'Strokes', 'Vol (bbl)', 'Cum (bbl)'],
            data: List.generate(well.pumpLogs.length, (i) {
              final l = well.pumpLogs[i];
              return [
                '${i + 1}',
                df.format(l.startTime),
                df.format(l.endTime),
                (l.duration.inSeconds / 60.0).toStringAsFixed(1),
                l.spm.toStringAsFixed(0),
                l.strokes.toStringAsFixed(0),
                l.volumeBbl.toStringAsFixed(1),
                l.cumVolumeBbl.toStringAsFixed(1),
              ];
            }),
          ),
        ],
      ),
    );
    await Printing.layoutPdf(onLayout: (_) async => doc.save());
  }

  static Future<void> printUserGuidePdf() async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (_) => [
          pw.Header(level: 0, child: pw.Text('NWD Drilling Operations Suite v2.0 — User Guide')),
          pw.Paragraph(text: 'Complete field guide for Android & Windows multi-rig drilling engineering, well control, hydraulics, WITS/WITSML live telemetry, offline-first sync, and 5-tier Firebase RBAC.'),
          pw.Header(level: 1, text: '1. Five-Level Role Hierarchy (RBAC)'),
          pw.Bullet(text: 'Driller: Default role on Google Sign-In; full access to calculators & assigned rig daily shift logging.'),
          pw.Bullet(text: 'Toolpusher: Edit well, BHA, pump specs, review shift logs, export Excel/PDF.'),
          pw.Bullet(text: 'Supervisor: Monitor ALL rigs & wells across the company, Approve & Lock reports, view Audit Log.'),
          pw.Bullet(text: 'General Management: Company-wide rig/well monitor + promote/assign Drillers, Toolpushers & Supervisors.'),
          pw.Bullet(text: 'Developer: Full system control, Force Updates, all role management, full audit trail.'),
          pw.Header(level: 1, text: '2. Core Engineering Modules'),
          pw.Bullet(text: 'Pipe Tally & BHA Builder: API/IFP pipe catalog, custom BHA library, Neutral Point WOB, Buckling & Torque.'),
          pw.Bullet(text: 'Hydraulics & Pump Timer: Vol/Dia washout, Triplex/Duplex, Bit Nozzles TFA/HHP/HSI, SPP breakdown & ECD curve, Smart Flow Advisor.'),
          pw.Bullet(text: 'Engineering Suite: IWCF Kill Sheet + Influx Classifier, Pills & Displacement Schedule, Stuck Pipe Free Point & Zone Classifier, Mud Weight-Up (Barite/CaCO3/Hematite) + Dilution + Dry Slug, Lead/Tail Primary Cementing + Buoyancy Check, Multi-Station Minimum Curvature Survey (MD <-> TVD).'),
          pw.Bullet(text: 'Driller Large HUD & WITS/WITSML: Fullscreen 22-gauge control room + live WebSocket/Simulator telemetry.'),
        ],
      ),
    );
    await Printing.layoutPdf(onLayout: (_) async => doc.save());
  }

  static Future<String> exportTallyToExcel(WellModel well) async {
    final excel = Excel.createExcel();
    final sheet = excel['Pipe_Tally'];
    excel.delete('Sheet1');

    sheet.appendRow([
      TextCellValue('STD'),
      TextCellValue('Joint'),
      TextCellValue('Pipe'),
      TextCellValue('OD (in)'),
      TextCellValue('ID (in)'),
      TextCellValue('Wt (lb/ft)'),
      TextCellValue('Length (ft)'),
      TextCellValue('Cum DP (ft)'),
      TextCellValue('BHA+DP (ft)'),
      TextCellValue('Notes'),
    ]);

    double cumDp = 0.0;
    final bhaLen = well.bhaLengthFt;
    for (final j in well.tally) {
      cumDp += j.lengthFt;
      sheet.appendRow([
        IntCellValue(j.standNo),
        IntCellValue(j.jointNo),
        TextCellValue(j.pipeName),
        DoubleCellValue(j.odIn),
        DoubleCellValue(j.idIn),
        DoubleCellValue(j.weightLbFt),
        DoubleCellValue(j.lengthFt),
        DoubleCellValue(double.parse(cumDp.toStringAsFixed(2))),
        DoubleCellValue(double.parse((bhaLen + cumDp).toStringAsFixed(2))),
        TextCellValue(j.notes),
      ]);
    }

    final dir = await getApplicationDocumentsDirectory();
    final safeName = well.name.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final filePath = '${dir.path}${Platform.pathSeparator}NWD_Tally_$safeName.xlsx';
    final bytes = excel.encode();
    if (bytes != null) {
      await File(filePath).writeAsBytes(bytes, flush: true);
    }
    return filePath;
  }

  /// Parses pasted CSV / tab-separated lengths (one length per line or `length,note`) into TallyJoints.
  static List<TallyJoint> parseTallyCsv(
    String rawText, {
    required int startJointNo,
    required String pipeName,
    required double odIn,
    required double idIn,
    required double weightLbFt,
  }) {
    final result = <TallyJoint>[];
    int jnt = startJointNo;
    for (final rawLine in rawText.split(RegExp(r'\r?\n'))) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      final parts = line.split(RegExp(r'[,\t;]+'));
      final len = double.tryParse(parts.first.trim());
      if (len == null || len <= 0) continue;
      final note = parts.length > 1 ? parts.sublist(1).join(' ').trim() : '';
      result.add(TallyJoint(
        id: 'imp_${DateTime.now().microsecondsSinceEpoch}_$jnt',
        standNo: ((jnt - 1) ~/ 3) + 1,
        jointNo: jnt,
        pipeName: pipeName,
        odIn: odIn,
        idIn: idIn,
        weightLbFt: weightLbFt,
        lengthFt: len,
        notes: note,
      ));
      jnt++;
    }
    return result;
  }
}
