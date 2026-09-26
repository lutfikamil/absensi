enum AppRole { owner, staff, karyawan }

extension AppRoleX on AppRole {
  String get value => switch (this) {
    AppRole.owner => 'owner',
    AppRole.staff => 'staff',
    AppRole.karyawan => 'karyawan',
  };

  static AppRole? parse(String? value) {
    switch ((value ?? '').trim().toLowerCase()) {
      case 'owner':
        return AppRole.owner;
      case 'staff':
        return AppRole.staff;
      case 'karyawan':
        return AppRole.karyawan;
      default:
        return null;
    }
  }
}

class UserAccess {
  final AppRole role;
  final String? jabatan;
  final bool canSeeDashboard;
  final bool canSeeEmployees;
  final bool canSeeAttendance;
  final bool canSeeHistory;
  final bool canSeeReports;
  final bool canSeeSettings;
  final bool canSubmitWaste;
  final bool canSubmitPackage;

  const UserAccess({
    required this.role,
    this.jabatan,
    required this.canSeeDashboard,
    required this.canSeeEmployees,
    required this.canSeeAttendance,
    required this.canSeeHistory,
    required this.canSeeReports,
    required this.canSeeSettings,
    required this.canSubmitWaste,
    required this.canSubmitPackage,
  });

  static bool isValidRole(String? role) => AppRoleX.parse(role) != null;

  static UserAccess fromProfile(Map<String, dynamic>? data) {
    final role =
        AppRoleX.parse((data?['role'] ?? '').toString()) ?? AppRole.karyawan;
    final jabatan = (data?['jabatan'] ?? '').toString();
    return UserAccess.forRole(role, jabatan: jabatan);
  }

  factory UserAccess.forRole(AppRole role, {String? jabatan}) {
    final isOmpreng = const [
      'ompreng',
      'koor ompreng',
    ].contains((jabatan ?? '').trim().toLowerCase());
    final isPemorsian = const [
      'pemorsian',
      'koor pemorsian',
    ].contains((jabatan ?? '').trim().toLowerCase());

    switch (role) {
      case AppRole.owner:
        return const UserAccess(
          role: AppRole.owner,
          canSeeDashboard: true,
          canSeeEmployees: true,
          canSeeAttendance: true,
          canSeeHistory: true,
          canSeeReports: true,
          canSeeSettings: true,
          canSubmitWaste: true,
          canSubmitPackage: true,
        );
      case AppRole.staff:
        return const UserAccess(
          role: AppRole.staff,
          canSeeDashboard: true,
          canSeeEmployees: true,
          canSeeAttendance: true,
          canSeeHistory: true,
          canSeeReports: true,
          canSeeSettings: false,
          canSubmitWaste: true,
          canSubmitPackage: true,
        );
      case AppRole.karyawan:
        return UserAccess(
          role: AppRole.karyawan,
          jabatan: jabatan,
          canSeeDashboard: true,
          canSeeEmployees: false,
          canSeeAttendance: true,
          canSeeHistory: false,
          canSeeReports: true,
          canSeeSettings: false,
          canSubmitWaste: isOmpreng,
          canSubmitPackage: isPemorsian,
        );
    }
  }

  bool canAccess(String feature) {
    switch (feature.toLowerCase()) {
      case 'dashboard':
        return canSeeDashboard;
      case 'employees':
        return canSeeEmployees;
      case 'attendance':
        return canSeeAttendance;
      case 'history':
        return canSeeHistory;
      case 'reports':
        return canSeeReports;
      case 'settings':
        return canSeeSettings;
      case 'waste':
        return canSubmitWaste;
      case 'package':
        return canSubmitPackage;
      default:
        return false;
    }
  }
}

class HomePagePermissions extends UserAccess {
  const HomePagePermissions({
    required super.role,
    super.jabatan,
    required super.canSeeDashboard,
    required super.canSeeEmployees,
    required super.canSeeAttendance,
    required super.canSeeHistory,
    required super.canSeeReports,
    required super.canSeeSettings,
    required super.canSubmitWaste,
    required super.canSubmitPackage,
  });

  static bool isValidRole(String? role) => UserAccess.isValidRole(role);

  factory HomePagePermissions.forRole(String role, {String? jabatan}) {
    final resolved = AppRoleX.parse(role) ?? AppRole.karyawan;
    return HomePagePermissions._fromAccess(
      UserAccess.forRole(resolved, jabatan: jabatan),
    );
  }

  factory HomePagePermissions._fromAccess(UserAccess access) {
    return HomePagePermissions(
      role: access.role,
      jabatan: access.jabatan,
      canSeeDashboard: access.canSeeDashboard,
      canSeeEmployees: access.canSeeEmployees,
      canSeeAttendance: access.canSeeAttendance,
      canSeeHistory: access.canSeeHistory,
      canSeeReports: access.canSeeReports,
      canSeeSettings: access.canSeeSettings,
      canSubmitWaste: access.canSubmitWaste,
      canSubmitPackage: access.canSubmitPackage,
    );
  }
}
