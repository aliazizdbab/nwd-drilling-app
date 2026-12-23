/// Five-level Role-Based Access Control (RBAC) for NWD Drilling Operations.
enum UserRole {
  driller('driller', 'الحفار', 'Driller', 1),
  toolpusher('toolpusher', 'التولبوشر', 'Toolpusher', 2),
  supervisor('supervisor', 'السبرفايزر', 'Supervisor', 3),
  generalManagement('general_management', 'الإدارة العامة', 'General Management', 4),
  developer('developer', 'المطورين', 'Developer', 5);

  final String key;
  final String labelAr;
  final String labelEn;
  final int level;

  const UserRole(this.key, this.labelAr, this.labelEn, this.level);

  static UserRole fromKey(String? key) {
    for (final r in UserRole.values) {
      if (r.key == key) return r;
    }
    return UserRole.driller;
  }

  String label(bool isAr) => isAr ? labelAr : labelEn;

  // --- Permission Helpers ---

  /// Supervisor, General Management, and Developers can view ALL rigs & wells.
  bool get canViewAllRigs => level >= UserRole.supervisor.level;

  /// Toolpusher and above can edit Well, BHA, and Pump technical specifications.
  bool get canEditWellSpecs => level >= UserRole.toolpusher.level;

  /// Supervisor and above can create/manage rigs & wells and approve/lock reports.
  bool get canManageRigsAndWells => level >= UserRole.supervisor.level;

  /// Supervisor and above can Approve & Lock well reports.
  bool get canApproveAndLock => level >= UserRole.supervisor.level;

  /// Supervisor and above can view the immutable Audit Log.
  bool get canViewAuditLog => level >= UserRole.supervisor.level;

  /// General Management and Developers can manage users & assign roles/rigs.
  bool get canManageUsers => level >= UserRole.generalManagement.level;

  /// Only Developers can assign General Management / Developer roles & manage Force Updates.
  bool get isDeveloper => this == UserRole.developer;

  /// Returns the roles this user is allowed to assign to others.
  List<UserRole> get assignableRoles {
    if (this == UserRole.developer) return UserRole.values;
    if (this == UserRole.generalManagement) {
      return [UserRole.driller, UserRole.toolpusher, UserRole.supervisor];
    }
    return const [];
  }
}

class AppUser {
  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;
  final UserRole role;
  final List<String> assignedRigIds;
  final String? activeRigId;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
    required this.role,
    required this.assignedRigIds,
    this.activeRigId,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AppUser.offlineGuest() {
    final now = DateTime.now();
    return AppUser(
      uid: 'local_offline_user',
      email: 'offline@nwd.local',
      displayName: 'حفار محلي (Offline)',
      role: UserRole.driller,
      assignedRigIds: const ['rig_local_1'],
      activeRigId: 'rig_local_1',
      createdAt: now,
      updatedAt: now,
    );
  }

  AppUser copyWith({
    String? displayName,
    String? photoUrl,
    UserRole? role,
    List<String>? assignedRigIds,
    String? activeRigId,
    DateTime? updatedAt,
  }) {
    return AppUser(
      uid: uid,
      email: email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      role: role ?? this.role,
      assignedRigIds: assignedRigIds ?? this.assignedRigIds,
      activeRigId: activeRigId ?? this.activeRigId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'email': email,
        'displayName': displayName,
        'photoUrl': photoUrl,
        'role': role.key,
        'assignedRigIds': assignedRigIds,
        'activeRigId': activeRigId,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory AppUser.fromJson(Map<String, dynamic> json) {
    return AppUser(
      uid: (json['uid'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      displayName: (json['displayName'] ?? 'User').toString(),
      photoUrl: json['photoUrl']?.toString(),
      role: UserRole.fromKey(json['role']?.toString()),
      assignedRigIds: (json['assignedRigIds'] as List<dynamic>? ?? const [])
          .map((e) => e.toString())
          .toList(),
      activeRigId: json['activeRigId']?.toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
