import 'package:flutter_test/flutter_test.dart';
import 'package:nwd_drilling_app/core/auth/user_role.dart';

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
}
