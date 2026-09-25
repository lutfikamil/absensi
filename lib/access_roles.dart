/// Roles whose users are linked to one `karyawan` document and may submit
/// their own attendance.
///
/// `relawan` is retained for profiles created by earlier versions of the app;
/// newly activated accounts use `karyawan`.
bool isSelfAttendanceRole(String? role) =>
    role == 'karyawan' || role == 'relawan';
