import 'dart:io';

import 'package:excel/excel.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:nwd_drilling_app/core/models/drilling_models.dart';

/// Generates PDF drilling reports, Excel Pipe Tally workbooks, and WhatsApp handover summaries.
class ExportService {
  const ExportService._();

  static String buildWhatsAppHandover(RigModel rig, WellModel well) {
    final df = DateFormat('yyyy-MM-dd HH:mm');
    return '''
*NWD Drilling Handover Summary*
Rig: ${rig.name} | Field: ${well.fieldName}
Well: ${well.name} | Time: ${df.format(DateTime.now())}
Operation: ${well.currentOperation}
--------------------------------
Bit Depth: ${well.currentBitDepthFt.toStringAsFixed(1)} ft
Hole Depth (MD): ${well.holeDepthFt.toStringAsFixed(1)} ft | TD: ${well.targetDepthFt.toStringAsFixed(1)} ft
Casing Shoe: ${well.casingShoeFt.toStringAsFixed(1)} ft | TVD: ${well.tvdFt.toStringAsFixed(1)} ft
BHA Length: ${well.bhaLengthFt.toStringAsFixed(1)} ft | Stands Out: ${well.standsOut}
--------------------------------
MW: ${well.mudWeightPpg.toStringAsFixed(2)} ppg | ECD: ${well.ecdPpg.toStringAsFixed(2)} ppg
Flow: ${well.flowRateGpm.toStringAsFixed(1)} GPM (${well.spm.toStringAsFixed(0)} SPM) | AV: ${well.annularVelocityFtMin.toStringAsFixed(1)} ft/min
Bottoms-Up: ${well.bottomsUpStrokes.toStringAsFixed(0)} stk | Total Circ: ${well.totalCircStrokes.toStringAsFixed(0)} stk
Buoyed String Wt: ${well.buoyedStringWeightKlb.toStringAsFixed(1)} klb | Est HL: ${well.estimatedHookLoadKlb.toStringAsFixed(1)} klb
Status: ${well.isApprovedLocked ? 'APPROVED & LOCKED' : 'OPEN / ACTIVE'}
''';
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
          pw.Text('Rig: ${rig.name}  |  Field: ${well.fieldName}  |  Well: ${well.name}'),
          pw.SizedBox(height: 10),
          pw.TableHelper.fromTextArray(
            headers: ['Parameter', 'Value', 'Parameter', 'Value'],
            data: [
              ['Current Op', well.currentOperation, 'Target Depth', '${well.targetDepthFt.toStringAsFixed(1)} ft'],
              ['Hole Depth', '${well.holeDepthFt.toStringAsFixed(1)} ft', 'Bit Depth', '${well.currentBitDepthFt.toStringAsFixed(1)} ft'],
              ['Casing Shoe', '${well.casingShoeFt.toStringAsFixed(1)} ft', 'TVD', '${well.tvdFt.toStringAsFixed(1)} ft'],
              ['Mud Weight', '${well.mudWeightPpg.toStringAsFixed(2)} ppg', 'ECD', '${well.ecdPpg.toStringAsFixed(2)} ppg'],
              ['Flow Rate', '${well.flowRateGpm.toStringAsFixed(1)} GPM', 'Annular Vel', '${well.annularVelocityFtMin.toStringAsFixed(1)} ft/min'],
              ['String Vol', '${well.stringVolumeBbl.toStringAsFixed(1)} bbl', 'Annular Vol', '${well.annularVolumeBbl.toStringAsFixed(1)} bbl'],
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
}
