import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:lmdigital_absensi/access_roles.dart';
import 'package:lmdigital_absensi/absensi_page.dart';
import 'package:lmdigital_absensi/laporan_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  initializeDateFormatting('id_ID');
  test('attendance type distinguishes check-in and check-out', () {
    expect(AttendanceType.masuk, isNot(AttendanceType.pulang));
  });

  test('both employee role names can use self-service attendance', () {
    expect(isSelfAttendanceRole('karyawan'), isTrue);
    expect(isSelfAttendanceRole('relawan'), isTrue);
    expect(isSelfAttendanceRole('owner'), isFalse);
  });

  test('role permissions keep settings and employee management owner-only', () {
    expect(
      hasPermission(AppRole.owner, AppPermission.manageSettings),
      isTrue,
    );
    expect(
      hasPermission(AppRole.staff, AppPermission.manageSettings),
      isFalse,
    );
    expect(
      hasPermission(AppRole.staff, AppPermission.manageEmployees),
      isFalse,
    );
    expect(
      hasPermission(AppRole.staff, AppPermission.manageAttendance),
      isTrue,
    );
    expect(appRoleFromValue('relawan'), AppRole.employee);
    expect(appRoleFromValue('unknown'), AppRole.unknown);
  });

  test('pending employee accounts cannot use self-service attendance yet', () {
    expect(isEmployeeActive(employeeStatusPendingActivation), isFalse);
    expect(isEmployeeActive(employeeStatusActive), isTrue);
  });

  test('laporan export builds global and detail headers with counts', () {
    final report = buildLaporanReport(
      employees: [
        {'id': 'emp-1', 'nama': 'Ayu', 'jabatan': 'Staff'},
        {'id': 'emp-2', 'nama': 'Budi', 'jabatan': 'Driver'},
      ],
      attendance: [
        {
          'karyawanId': 'emp-1',
          'nama': 'Ayu',
          'status': 'hadir',
          'tanggal': Timestamp.fromDate(DateTime(2026, 9, 1)),
          'jamMasuk': Timestamp.fromDate(DateTime(2026, 9, 1, 8, 0)),
          'jamPulang': Timestamp.fromDate(DateTime(2026, 9, 1, 17, 0)),
          'lokasiMasuk': {'latitude': -6.2, 'longitude': 106.8},
        },
        {
          'karyawanId': 'emp-1',
          'nama': 'Ayu',
          'status': 'absen',
          'tanggal': Timestamp.fromDate(DateTime(2026, 9, 2)),
          'jamMasuk': null,
          'jamPulang': null,
          'lokasiMasuk': null,
        },
        {
          'karyawanId': 'emp-2',
          'nama': 'Budi',
          'status': 'hadir',
          'tanggal': Timestamp.fromDate(DateTime(2026, 9, 3)),
          'jamMasuk': Timestamp.fromDate(DateTime(2026, 9, 3, 9, 0)),
          'jamPulang': Timestamp.fromDate(DateTime(2026, 9, 3, 18, 0)),
          'lokasiMasuk': {'latitude': -6.3, 'longitude': 106.9},
        },
      ],
    );

    expect(report['globalHeaders'], [
      'No',
      'Nama',
      'Jabatan',
      'Hadir',
      'Absen',
      'Gaji',
      'Total Gaji',
    ]);
    expect(report['detailHeaders'], [
      'No',
      'Nama',
      'Jabatan',
      'Hari Tanggal',
      'Jam Masuk',
      'Jam Keluar',
      'Lokasi',
    ]);
    expect(report['globalRows'][0], [1, 'Ayu', 'Staff', 1, 1, 0.0, 0.0]);
    expect(report['detailRows'][0][0], 1);
    expect(report['detailRows'][0][1], 'Budi');
    expect(report['detailRows'][0][2], 'Driver');
  });

  test('laporan report filters by name, jabatan, and date range', () {
    final report = buildLaporanReport(
      employees: [
        {'id': 'emp-1', 'nama': 'Ayu', 'jabatan': 'Staff', 'gaji': 150000},
        {'id': 'emp-2', 'nama': 'Budi', 'jabatan': 'Driver', 'gaji': 200000},
      ],
      attendance: [
        {
          'karyawanId': 'emp-1',
          'nama': 'Ayu',
          'status': 'hadir',
          'tanggal': Timestamp.fromDate(DateTime(2026, 9, 1)),
        },
        {
          'karyawanId': 'emp-2',
          'nama': 'Budi',
          'status': 'hadir',
          'tanggal': Timestamp.fromDate(DateTime(2026, 9, 2)),
        },
        {
          'karyawanId': 'emp-2',
          'nama': 'Budi',
          'status': 'hadir',
          'tanggal': Timestamp.fromDate(DateTime(2026, 9, 15)),
        },
      ],
      searchQuery: 'budi',
      jabatanFilter: 'Driver',
      startDate: DateTime(2026, 9, 2),
      endDate: DateTime(2026, 9, 10),
    );

    expect(report['globalRows'], [
      [1, 'Budi', 'Driver', 1, 0, 200000, 200000],
    ]);
    expect(report['detailRows'], [
      [1, 'Budi', 'Driver', 'Rabu, 02 Sep 2026', '-', '-', 'Belum ada lokasi'],
    ]);
  });
}
