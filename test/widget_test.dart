import 'package:flutter_test/flutter_test.dart';
import 'package:nwd_drilling_app/core/ai/well_auditor.dart';
import 'package:nwd_drilling_app/core/auth/user_role.dart';
import 'package:nwd_drilling_app/core/models/drilling_models.dart';
import 'package:nwd_drilling_app/core/services/export_service.dart';
import 'package:nwd_drilling_app/core/services/wits_service.dart';

void main() {
  group('5-Level RBAC Permissions Matrix', () {
    test('role hierarchy and rig visibility', () {
      expect(UserRole.driller.canViewAllRigs, isFalse);
      expect(UserRole.toolpusher.canViewAllRigs, isFalse);
      expect(UserRole.supervisor.canViewAllRigs, isTrue);
      expect(UserRole.generalManagement.canViewAllRigs, isTrue);
      expect(UserRole.developer.canViewAllRigs, isTrue);
    });

    test('approval lock, specs, and user management permissions', () {
      expect(UserRole.driller.canEditWellSpecs, isFalse);
      expect(UserRole.toolpusher.canEditWellSpecs, isTrue);
      expect(UserRole.toolpusher.canApproveAndLock, isFalse);
      expect(UserRole.supervisor.canApproveAndLock, isTrue);
      expect(UserRole.supervisor.canManageUsers, isFalse);
      expect(UserRole.generalManagement.canManageUsers, isTrue);
      expect(
        UserRole.generalManagement.assignableRoles,
        equals([UserRole.driller, UserRole.toolpusher, UserRole.supervisor]),
      );
      expect(UserRole.developer.assignableRoles, equals(UserRole.values));
    });
  });

  group('WITS Level-0 & WITSML JSON Parser + CSV Tally Importer', () {
    test('parses standard WITS Level-0 Record 01 frame', () {
      final pkt = WitsService.parseFrame('&&\n01088450.5\n01108455.0\n011624.5\n012382\n0130421.2\n!!');
      expect(pkt.bitDepthFt, closeTo(8450.5, 0.01));
      expect(pkt.holeDepthFt, closeTo(8455.0, 0.01));
      expect(pkt.wobKlb, closeTo(24.5, 0.01));
      expect(pkt.spm, closeTo(82.0, 0.01));
      expect(pkt.pitVolBbl, closeTo(421.2, 0.01));
    });

    test('parses JSON WITSML telemetry frame', () {
      final pkt = WitsService.parseFrame('{"bitDepth": 9100.2, "wob": 28.0, "spp": 2450}');
      expect(pkt.bitDepthFt, closeTo(9100.2, 0.01));
      expect(pkt.wobKlb, closeTo(28.0, 0.01));
      expect(pkt.sppPsi, closeTo(2450.0, 0.01));
    });

    test('parses pasted CSV pipe tally lengths and notes', () {
      final joints = ExportService.parseTallyCsv(
        '31.25\n31.18, Hardband\n31.30\tInspect',
        startJointNo: 1,
        pipeName: '5" DP 19.50#',
        odIn: 5.0,
        idIn: 4.276,
        weightLbFt: 19.5,
      );
      expect(joints.length, 3);
      expect(joints[0].standNo, 1);
      expect(joints[1].notes, 'Hardband');
      expect(joints[2].lengthFt, closeTo(31.30, 0.001));
    });
  });

  group('WellAuditor — Automated 16-Rule Input Error & Anomaly Scanner', () {
    test('flags physically impossible TVD > MD, DP ID >= OD, and Pit Gain alarm', () {
      final broken = WellModel.sample(id: 'w_err', rigId: 'r1').copyWith(
        dpOdIn: 4.0,
        dpIdIn: 4.5,
        tvdFt: 9500,
        holeDepthFt: 8420,
        actualPitVolBbl: 430,
        baselinePitVolBbl: 420,
      );
      final findings = WellAuditor.audit(broken);
      final codes = findings.map((f) => f.code).toSet();
      expect(codes, contains('GEO_DP_ID_GT_OD'));
      expect(codes, contains('DEP_TVD_GT_MD'));
      expect(codes, contains('WC_PIT_GAIN_ALARM'));
    });

    test('passes clean well with zero critical input errors', () {
      final clean = WellModel.sample(id: 'w_ok', rigId: 'r1');
      final criticals = WellAuditor.audit(clean).where((f) => f.severity == AuditSeverity.critical);
      expect(criticals, isEmpty);
    });
  });
}
