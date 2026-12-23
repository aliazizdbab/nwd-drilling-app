import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nwd_drilling_app/core/ai/agent_control_server.dart';
import 'package:nwd_drilling_app/core/ai/ai_assistant_service.dart';
import 'package:nwd_drilling_app/core/auth/user_role.dart';
import 'package:nwd_drilling_app/core/l10n/app_strings.dart';
import 'package:nwd_drilling_app/core/models/drilling_models.dart';
import 'package:nwd_drilling_app/core/services/firebase_service.dart';
import 'package:nwd_drilling_app/core/services/updater_service.dart';
import 'package:nwd_drilling_app/core/services/wits_service.dart';
import 'package:nwd_drilling_app/core/units/unit_converter.dart';

enum SyncStatus {
  offline,
  synced,
  syncing,
  pendingChanges,
}

class AppState extends ChangeNotifier {
  static const _kStorageKey = 'nwd_drilling_offline_store_v2';

  final FirebaseService firebaseService;
  final UpdaterService updaterService;
  final WitsService witsService = WitsService();
  final AiAssistantService aiService = AiAssistantService();
  final AgentControlServer agentServer = AgentControlServer();

  bool isArabic = true;
  UnitSystem unitSystem = UnitSystem.oilfield;
  SyncStatus syncStatus = SyncStatus.offline;
  bool isLoading = true;
  String? lastError;

  AppUser currentUser = AppUser.offlineGuest();
  List<AppUser> allUsers = [];
  List<RigModel> _rigs = [];
  List<WellModel> _wells = [];
  List<BhaComponent> customBhaLibrary = [];
  List<AuditLogEntry> auditLogs = [];

  String activeRigId = '';
  String activeWellId = '';

  // Undo stack for Driller depth movements
  final List<(double bitDepth, double holeDepth, int standsOut)> _drillerUndoStack = [];

  UpdateInfo? availableUpdate;

  AppState({
    required this.firebaseService,
    required this.updaterService,
  });

  AppStrings get s => AppStrings(isArabic);
  bool get canUndoDrillerMove => _drillerUndoStack.isNotEmpty;

  List<RigModel> get visibleRigs {
    if (currentUser.role.canViewAllRigs) return List.unmodifiable(_rigs);
    final assigned = _rigs
        .where((r) => currentUser.assignedRigIds.contains(r.id) || r.id.startsWith('sandbox_'))
        .toList();
    return assigned.isNotEmpty ? assigned : _rigs.take(1).toList();
  }

  RigModel get activeRig {
    final list = visibleRigs;
    return list.firstWhere((r) => r.id == activeRigId, orElse: () => list.first);
  }

  List<WellModel> get wellsForActiveRig {
    final rid = activeRig.id;
    return _wells.where((w) => w.rigId == rid).toList();
  }

  List<WellModel> get allVisibleWells {
    final rigIds = visibleRigs.map((r) => r.id).toSet();
    return _wells.where((w) => rigIds.contains(w.rigId)).toList();
  }

  WellModel get activeWell {
    final list = wellsForActiveRig;
    if (list.isEmpty) {
      return WellModel.sample(id: 'well_fallback', rigId: activeRig.id);
    }
    return list.firstWhere((w) => w.id == activeWellId, orElse: () => list.first);
  }

  bool get canEditActiveWell {
    final w = activeWell;
    if (w.isApprovedLocked) return currentUser.role.canApproveAndLock;
    return true;
  }

  bool get canEditActiveWellSpecs {
    if (!canEditActiveWell) return false;
    if (activeRig.id.startsWith('sandbox_')) return true;
    return currentUser.role.canEditWellSpecs;
  }

  Future<void> initialize({FirebaseOptions? firebaseOptions}) async {
    isLoading = true;
    notifyListeners();

    await _loadLocalStore();
    await aiService.loadConfig();
    if (_rigs.isEmpty) {
      _seedInitialData();
      await _saveLocalStore();
    }

    final fbReady = await firebaseService.tryInitialize(options: firebaseOptions);
    syncStatus = fbReady ? SyncStatus.synced : SyncStatus.offline;

    isLoading = false;
    notifyListeners();

    checkForUpdatesSilently();
  }

  void _seedInitialData() {
    final now = DateTime.now();
    _rigs = [
      RigModel(id: 'rig_nwd_101', name: 'NWD Rig-101', fieldName: 'North Field', status: 'active', updatedAt: now),
      RigModel(id: 'rig_nwd_204', name: 'NWD Rig-204', fieldName: 'East Desert', status: 'active', updatedAt: now),
    ];
    _wells = [
      WellModel.sample(id: 'well_42a', rigId: 'rig_nwd_101', name: 'NWD-42A'),
      WellModel.sample(id: 'well_19b', rigId: 'rig_nwd_204', name: 'ED-19B'),
    ];
    activeRigId = _rigs.first.id;
    activeWellId = _wells.first.id;
    currentUser = currentUser.copyWith(
      role: UserRole.developer,
      assignedRigIds: ['rig_nwd_101', 'rig_nwd_204'],
      activeRigId: 'rig_nwd_101',
    );
    allUsers = [
      currentUser,
      AppUser(uid: 'demo_driller', email: 'driller@nwd.com', displayName: 'أحمد الحفار', role: UserRole.driller, assignedRigIds: const ['rig_nwd_101'], activeRigId: 'rig_nwd_101', createdAt: now, updatedAt: now),
      AppUser(uid: 'demo_tp', email: 'toolpusher@nwd.com', displayName: 'خالد التولبوشر', role: UserRole.toolpusher, assignedRigIds: const ['rig_nwd_101'], activeRigId: 'rig_nwd_101', createdAt: now, updatedAt: now),
      AppUser(uid: 'demo_sup', email: 'supervisor@nwd.com', displayName: 'م. سامي السبرفايزر', role: UserRole.supervisor, assignedRigIds: const ['rig_nwd_101', 'rig_nwd_204'], activeRigId: 'rig_nwd_101', createdAt: now, updatedAt: now),
      AppUser(uid: 'demo_gm', email: 'gm@nwd.com', displayName: 'الإدارة العامة NWD', role: UserRole.generalManagement, assignedRigIds: const ['rig_nwd_101', 'rig_nwd_204'], activeRigId: 'rig_nwd_101', createdAt: now, updatedAt: now),
    ];
  }

  Future<void> _loadLocalStore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kStorageKey) ?? prefs.getString('nwd_drilling_offline_store_v1');
      if (raw == null || raw.isEmpty) return;
      final map = jsonDecode(raw) as Map<String, dynamic>;
      isArabic = (map['isArabic'] as bool?) ?? true;
      unitSystem = (map['unitSystem'] == 'metric') ? UnitSystem.metric : UnitSystem.oilfield;
      if (map['currentUser'] is Map) {
        currentUser = AppUser.fromJson(Map<String, dynamic>.from(map['currentUser'] as Map));
      }
      if (map['allUsers'] is List) {
        allUsers = (map['allUsers'] as List)
            .map((e) => AppUser.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      if (map['rigs'] is List) {
        _rigs = (map['rigs'] as List)
            .map((e) => RigModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      if (map['wells'] is List) {
        _wells = (map['wells'] as List)
            .map((e) => WellModel.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      if (map['customBhaLibrary'] is List) {
        customBhaLibrary = (map['customBhaLibrary'] as List)
            .map((e) => BhaComponent.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      if (map['auditLogs'] is List) {
        auditLogs = (map['auditLogs'] as List)
            .map((e) => AuditLogEntry.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
      activeRigId = (map['activeRigId'] ?? '').toString();
      activeWellId = (map['activeWellId'] ?? '').toString();
    } catch (e) {
      debugPrint('Failed to load offline store: $e');
    }
  }

  Future<void> _saveLocalStore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final payload = jsonEncode({
        'isArabic': isArabic,
        'unitSystem': unitSystem == UnitSystem.metric ? 'metric' : 'oilfield',
        'currentUser': currentUser.toJson(),
        'allUsers': allUsers.map((u) => u.toJson()).toList(),
        'rigs': _rigs.map((r) => r.toJson()).toList(),
        'wells': _wells.map((w) => w.toJson()).toList(),
        'customBhaLibrary': customBhaLibrary.map((b) => b.toJson()).toList(),
        'auditLogs': auditLogs.take(250).map((a) => a.toJson()).toList(),
        'activeRigId': activeRigId,
        'activeWellId': activeWellId,
      });
      await prefs.setString(_kStorageKey, payload);
    } catch (e) {
      debugPrint('Failed to save offline store: $e');
    }
  }

  void toggleLanguage() {
    isArabic = !isArabic;
    _saveLocalStore();
    notifyListeners();
  }

  void toggleUnitSystem() {
    unitSystem = unitSystem == UnitSystem.oilfield ? UnitSystem.metric : UnitSystem.oilfield;
    _saveLocalStore();
    notifyListeners();
  }

  void selectRig(String rigId) {
    activeRigId = rigId;
    final rigWells = _wells.where((w) => w.rigId == rigId).toList();
    if (rigWells.isNotEmpty) activeWellId = rigWells.first.id;
    _saveLocalStore();
    notifyListeners();
  }

  void selectWell(String wellId) {
    activeWellId = wellId;
    _drillerUndoStack.clear();
    _saveLocalStore();
    notifyListeners();
  }

  Future<void> drillerMoveDepth(double deltaFt, int deltaStands, String label) async {
    if (!canEditActiveWell) return;
    final w = activeWell;
    _drillerUndoStack.add((w.currentBitDepthFt, w.holeDepthFt, w.standsOut));
    if (_drillerUndoStack.length > 30) _drillerUndoStack.removeAt(0);
    final nextBit = (w.currentBitDepthFt + deltaFt).clamp(0.0, w.targetDepthFt + 1000);
    final nextHole = nextBit > w.holeDepthFt ? nextBit : w.holeDepthFt;
    final nextSO = (w.standsOut + deltaStands).clamp(0, 500);
    await updateActiveWell(
      w.copyWith(currentBitDepthFt: nextBit, holeDepthFt: nextHole, standsOut: nextSO),
      auditAction: 'DRILLER_MOVE_$label',
    );
  }

  Future<void> undoDrillerMove() async {
    if (_drillerUndoStack.isEmpty || !canEditActiveWell) return;
    final prev = _drillerUndoStack.removeLast();
    await updateActiveWell(
      activeWell.copyWith(currentBitDepthFt: prev.$1, holeDepthFt: prev.$2, standsOut: prev.$3),
      auditAction: 'DRILLER_UNDO_MOVE',
    );
  }

  void applyWitsPacket(WitsPacket pkt) {
    if (!canEditActiveWell) return;
    final w = activeWell;
    final next = w.copyWith(
      currentBitDepthFt: pkt.bitDepthFt ?? w.currentBitDepthFt,
      holeDepthFt: pkt.holeDepthFt != null && pkt.holeDepthFt! > w.holeDepthFt ? pkt.holeDepthFt : w.holeDepthFt,
      actualWobKlb: pkt.wobKlb ?? w.actualWobKlb,
      surfaceRpm: pkt.rpm ?? w.surfaceRpm,
      spm: pkt.spm ?? w.spm,
      actualPitVolBbl: pkt.pitVolBbl ?? w.actualPitVolBbl,
    );
    final idx = _wells.indexWhere((x) => x.id == next.id);
    if (idx >= 0) _wells[idx] = next;
    notifyListeners();
  }

  Future<void> addCustomBhaTool(BhaComponent tool, {bool alsoInsert = false}) async {
    customBhaLibrary = [...customBhaLibrary, tool];
    if (alsoInsert && canEditActiveWellSpecs) {
      final list = List<BhaComponent>.from(activeWell.bha)..add(tool);
      await updateActiveWell(activeWell.copyWith(bha: list), auditAction: 'INSERT_CUSTOM_BHA');
    } else {
      await _saveLocalStore();
      notifyListeners();
    }
  }

  Future<void> updateActiveWell(WellModel updated, {String auditAction = 'UPDATE_WELL'}) async {
    final idx = _wells.indexWhere((w) => w.id == updated.id);
    if (idx >= 0) {
      _wells[idx] = updated.copyWith(updatedAt: DateTime.now());
    } else {
      _wells.add(updated);
    }
    _appendAudit(auditAction, 'rigs/${updated.rigId}/wells/${updated.id}', updated.name);
    await _saveLocalStore();
    notifyListeners();

    if (firebaseService.isReady) {
      syncStatus = SyncStatus.syncing;
      notifyListeners();
      try {
        await firebaseService.syncWell(
          updated,
          isPersonalSandbox: updated.rigId.startsWith('sandbox_'),
          uid: currentUser.uid,
        );
        syncStatus = SyncStatus.synced;
      } catch (_) {
        syncStatus = SyncStatus.pendingChanges;
      }
      notifyListeners();
    } else {
      syncStatus = SyncStatus.offline;
      notifyListeners();
    }
  }

  Future<void> addRig({required String name, required String fieldName, String contractor = 'NWD'}) async {
    if (!currentUser.role.canManageRigsAndWells) return;
    final id = 'rig_${DateTime.now().millisecondsSinceEpoch}';
    final rig = RigModel(id: id, name: name, fieldName: fieldName, contractor: contractor, updatedAt: DateTime.now());
    _rigs.add(rig);
    final initialWell = WellModel.sample(id: 'well_${DateTime.now().millisecondsSinceEpoch}', rigId: id, name: '$name-W1');
    _wells.add(initialWell);
    activeRigId = id;
    activeWellId = initialWell.id;
    _appendAudit('ADD_RIG', 'rigs/$id', '$name ($fieldName)');
    await _saveLocalStore();
    notifyListeners();
    if (firebaseService.isReady) {
      await firebaseService.syncRig(rig, uid: currentUser.uid);
      await firebaseService.syncWell(initialWell, isPersonalSandbox: false, uid: currentUser.uid);
    }
  }

  Future<void> addWellFromWizard(WellModel newWell) async {
    if (!currentUser.role.canEditWellSpecs) return;
    _wells.add(newWell);
    activeRigId = newWell.rigId;
    activeWellId = newWell.id;
    _appendAudit('CREATE_WELL_WIZARD', 'rigs/${newWell.rigId}/wells/${newWell.id}', newWell.name);
    await _saveLocalStore();
    notifyListeners();
    if (firebaseService.isReady) {
      await firebaseService.syncWell(newWell, isPersonalSandbox: false, uid: currentUser.uid);
    }
  }

  Future<void> addWell({required String rigId, required String name, required String fieldName, double targetDepthFt = 10000}) async {
    final id = 'well_${DateTime.now().millisecondsSinceEpoch}';
    final well = WellModel.sample(id: id, rigId: rigId, name: name).copyWith(fieldName: fieldName, targetDepthFt: targetDepthFt);
    await addWellFromWizard(well);
  }

  Future<void> toggleApproveLockActiveWell() async {
    if (!currentUser.role.canApproveAndLock) return;
    final w = activeWell;
    final nextLock = !w.isApprovedLocked;
    await updateActiveWell(
      w.copyWith(isApprovedLocked: nextLock, approvedBy: nextLock ? currentUser.displayName : null),
      auditAction: nextLock ? 'APPROVE_LOCK_WELL' : 'UNLOCK_WELL',
    );
  }

  Future<void> signInWithGoogle() async {
    lastError = null;
    notifyListeners();
    try {
      final user = await firebaseService.signInWithGoogle();
      if (user != null) {
        currentUser = user;
        if (user.role == UserRole.driller && user.assignedRigIds.isEmpty) {
          final sandboxId = 'sandbox_${user.uid}';
          if (!_rigs.any((r) => r.id == sandboxId)) {
            _rigs.add(RigModel(
              id: sandboxId,
              name: isArabic ? 'مساحة الحفار الخاصة' : 'Personal Driller Sandbox',
              fieldName: 'Personal',
              updatedAt: DateTime.now(),
            ));
            _wells.add(WellModel.sample(id: 'personal_w1', rigId: sandboxId, name: 'My-Well-1'));
          }
          activeRigId = sandboxId;
          activeWellId = 'personal_w1';
        }
        _appendAudit('GOOGLE_SIGN_IN', 'users/${user.uid}', user.email);
        if (currentUser.role.canManageUsers) {
          final fetched = await firebaseService.fetchAllUsers();
          if (fetched.isNotEmpty) allUsers = fetched;
        }
        await _saveLocalStore();
      }
    } catch (e) {
      lastError = e.toString();
    }
    notifyListeners();
  }

  void switchLocalRole(UserRole role) {
    currentUser = currentUser.copyWith(role: role);
    _saveLocalStore();
    notifyListeners();
  }

  Future<void> updateUserRoleAndRigs({
    required String targetUid,
    required UserRole newRole,
    required List<String> assignedRigIds,
  }) async {
    if (!currentUser.role.canManageUsers) return;
    if (!currentUser.role.assignableRoles.contains(newRole)) return;

    final idx = allUsers.indexWhere((u) => u.uid == targetUid);
    if (idx >= 0) {
      allUsers[idx] = allUsers[idx].copyWith(role: newRole, assignedRigIds: assignedRigIds);
      if (currentUser.uid == targetUid) currentUser = allUsers[idx];
    }
    _appendAudit('UPDATE_USER_RBAC', 'users/$targetUid', '${newRole.key} -> $assignedRigIds');
    await _saveLocalStore();
    notifyListeners();

    if (firebaseService.isReady) {
      await firebaseService.updateUserRoleAndRigs(
        targetUid: targetUid,
        newRole: newRole,
        assignedRigIds: assignedRigIds,
      );
    }
  }

  void _appendAudit(String action, String targetPath, String details) {
    final entry = AuditLogEntry(
      id: 'log_${DateTime.now().millisecondsSinceEpoch}',
      actorUid: currentUser.uid,
      actorEmail: currentUser.email,
      actorRole: currentUser.role.key,
      action: action,
      targetPath: targetPath,
      details: details,
      timestamp: DateTime.now(),
    );
    auditLogs.insert(0, entry);
    if (firebaseService.isReady) {
      firebaseService.writeAuditLog(entry).catchError((_) {});
    }
  }

  Future<void> checkForUpdatesSilently() async {
    try {
      final info = await updaterService.checkForUpdate();
      if (info.hasUpdate) {
        availableUpdate = info;
        notifyListeners();
      }
    } catch (_) {}
  }

  String exportFullJsonBackup() {
    return const JsonEncoder.withIndent('  ').convert({
      'exportedAt': DateTime.now().toIso8601String(),
      'version': '2.0.0',
      'rigs': _rigs.map((r) => r.toJson()).toList(),
      'wells': _wells.map((w) => w.toJson()).toList(),
      'customBhaLibrary': customBhaLibrary.map((b) => b.toJson()).toList(),
    });
  }

  /// Imports a previously exported JSON backup safely and persists locally.
  Future<int> importFullJsonBackup(String rawJson) async {
    final map = jsonDecode(rawJson) as Map<String, dynamic>;
    int importedWells = 0;
    if (map['rigs'] is List) {
      for (final rawRig in (map['rigs'] as List)) {
        final r = RigModel.fromJson(Map<String, dynamic>.from(rawRig as Map));
        final idx = _rigs.indexWhere((x) => x.id == r.id);
        if (idx >= 0) {
          _rigs[idx] = r;
        } else {
          _rigs.add(r);
        }
      }
    }
    if (map['wells'] is List) {
      for (final rawWell in (map['wells'] as List)) {
        final w = WellModel.fromJson(Map<String, dynamic>.from(rawWell as Map));
        final idx = _wells.indexWhere((x) => x.id == w.id);
        if (idx >= 0) {
          _wells[idx] = w;
        } else {
          _wells.add(w);
        }
        importedWells++;
      }
    }
    if (map['customBhaLibrary'] is List) {
      customBhaLibrary = (map['customBhaLibrary'] as List)
          .map((e) => BhaComponent.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    _appendAudit('IMPORT_JSON_BACKUP', 'local_store', 'Imported $importedWells wells');
    await _saveLocalStore();
    notifyListeners();
    return importedWells;
  }

  @override
  void dispose() {
    witsService.stop();
    agentServer.stop();
    super.dispose();
  }
}
