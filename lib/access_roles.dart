/// The supported application roles.
///
/// Keep this separate from UI widgets so adding a role or changing its access
/// only requires updating this policy file. `relawan` remains a legacy value
/// for employee accounts created by earlier versions of the application.
enum AppRole { owner, staff, employee, unknown }

/// Features that can be displayed in the management home page.
enum AppPermission {
  viewDashboard,
  manageEmployees,
  manageAttendance,
  viewAttendanceHistory,
  viewReports,
  manageSettings,
}

/// Employee status before the employee completes their activation link.
const employeeStatusPendingActivation = 'menunggu_aktivasi';

/// Employee status that permits self-service attendance.
const employeeStatusActive = 'aktif';

bool isEmployeeActive(String? status) => status == employeeStatusActive;

AppRole appRoleFromValue(String? value) {
  switch (value?.trim().toLowerCase()) {
    case 'owner':
      return AppRole.owner;
    case 'staff':
      return AppRole.staff;
    case 'karyawan':
    case 'relawan':
      return AppRole.employee;
    default:
      return AppRole.unknown;
  }
}

const Map<AppRole, Set<AppPermission>> _rolePermissions = {
  AppRole.owner: {
    AppPermission.viewDashboard,
    AppPermission.manageEmployees,
    AppPermission.manageAttendance,
    AppPermission.viewAttendanceHistory,
    AppPermission.viewReports,
    AppPermission.manageSettings,
  },
  // Staff are limited to daily operational work. Employee data management,
  // attendance history, and service settings remain owner-only.
  AppRole.staff: {
    AppPermission.viewDashboard,
    AppPermission.manageAttendance,
    AppPermission.viewReports,
  },
  AppRole.employee: {},
  AppRole.unknown: {},
};

bool hasPermission(AppRole role, AppPermission permission) =>
    _rolePermissions[role]?.contains(permission) ?? false;

/// Roles whose users are linked to one `karyawan` document and may submit
/// their own attendance.
bool isSelfAttendanceRole(String? role) =>
    appRoleFromValue(role) == AppRole.employee;
