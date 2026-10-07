import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart' as excel;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

const List<String> daftarJabatan = [
  'Owner',
  'Admin',
  'Staff',
  'Cheff',
  'Persiapan',
  'Koor Persiapan',
  'Pengolahan',
  'Koor Pengolahan',
  'Pemorsian',
  'Koor Pemorsian',
  'Driver',
  'Koor Driver',
  'Ompreng',
  'Koor Ompreng',
  'Satpam',
  'CS',
];

String _normalizeJabatan(dynamic value) {
  final raw = (value ?? '').toString().trim();
  if (raw.isEmpty) return '-';

  final match = daftarJabatan.firstWhere(
    (item) => item.toLowerCase() == raw.toLowerCase(),
    orElse: () => raw,
  );

  return match;
}

String _resolveHistoricalJabatan(Map<String, dynamic>? data) {
  if (data == null) return '-';
  return _normalizeJabatan(
    data['jabatan'] ?? data['devisi'] ?? data['divisi'] ?? '-',
  );
}

const List<String> globalLaporanHeaders = [
  'No',
  'Nama',
  'Jabatan',
  'Hadir',
  'Ganti',
  'Absen',
  'Gaji',
  'Total Gaji',
];

const List<String> detailLaporanHeaders = [
  'No',
  'Nama',
  'Jabatan',
  'Hari Tanggal',
  'Jam Masuk',
  'Jam Keluar',
  'Lokasi',
];

const List<String> laporanLimbahHeaders = [
  'No',
  'Tanggal',
  'Nama',
  'Limbah Nasi (kg)',
  'Limbah Lauk (kg)',
  'Limbah Sayur (kg)',
  'Total Limbah',
];

List<Map<String, dynamic>> _filterEmployees({
  required List<Map<String, dynamic>> employees,
  required String searchQuery,
  String? jabatanFilter,
}) {
  final q = searchQuery.trim().toLowerCase();
  return employees.where((employee) {
    final nama = (employee['nama'] ?? '').toString().toLowerCase();
    final jabatan = _resolveHistoricalJabatan(employee).toLowerCase();

    final matchesQuery = q.isEmpty || nama.contains(q) || jabatan.contains(q);
    final matchesJabatan =
        jabatanFilter == null ||
        jabatanFilter.isEmpty ||
        jabatanFilter == 'Semua' ||
        jabatan == jabatanFilter.toLowerCase();

    return matchesQuery && matchesJabatan;
  }).toList();
}

List<Map<String, dynamic>> _filterAttendance({
  required List<Map<String, dynamic>> attendance,
  required List<Map<String, dynamic>> employees,
  required String searchQuery,
  String? jabatanFilter,
  DateTime? startDate,
  DateTime? endDate,
}) {
  final q = searchQuery.trim().toLowerCase();
  final employeeById = <String, Map<String, dynamic>>{};
  for (final employee in employees) {
    final id = (employee['id'] ?? employee['karyawanId'] ?? '').toString();
    if (id.isNotEmpty) {
      employeeById[id] = employee;
    }
  }

  return attendance.where((item) {
    final tanggal = (item['tanggal'] as Timestamp?)?.toDate();
    if (tanggal != null) {
      final normalizedStart = startDate == null
          ? null
          : DateTime(startDate.year, startDate.month, startDate.day);
      final normalizedEnd = endDate == null
          ? null
          : DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59, 999);

      if (normalizedStart != null && tanggal.isBefore(normalizedStart)) {
        return false;
      }
      if (normalizedEnd != null && tanggal.isAfter(normalizedEnd)) {
        return false;
      }
    } else if (startDate != null || endDate != null) {
      return false;
    }

    final nama = (item['nama'] ?? '').toString().toLowerCase();
    final employeeId = (item['karyawanId'] ?? '').toString();
    final employee = employeeById[employeeId];
    final jabatan = _normalizeJabatan(
      item['jabatan'] ??
          item['devisi'] ??
          item['divisi'] ??
          employee?['jabatan'] ??
          employee?['devisi'] ??
          employee?['divisi'] ??
          '',
    ).toLowerCase();

    final matchesQuery = q.isEmpty || nama.contains(q) || jabatan.contains(q);
    final matchesJabatan =
        jabatanFilter == null ||
        jabatanFilter.isEmpty ||
        jabatanFilter == 'Semua' ||
        jabatan == jabatanFilter.toLowerCase();

    return matchesQuery && matchesJabatan;
  }).toList();
}

Map<String, dynamic> buildLaporanReport({
  required List<Map<String, dynamic>> employees,
  required List<Map<String, dynamic>> attendance,
  String searchQuery = '',
  String? jabatanFilter,
  DateTime? startDate,
  DateTime? endDate,
}) {
  final filteredEmployees = _filterEmployees(
    employees: employees,
    searchQuery: searchQuery,
    jabatanFilter: jabatanFilter,
  );
  final filteredAttendance = _filterAttendance(
    attendance: attendance,
    employees: employees,
    searchQuery: searchQuery,
    jabatanFilter: jabatanFilter,
    startDate: startDate,
    endDate: endDate,
  );

  final employeeIndex = <String, Map<String, dynamic>>{};
  for (final employee in filteredEmployees) {
    final id = (employee['id'] ?? employee['karyawanId'] ?? '').toString();
    if (id.isNotEmpty) {
      employeeIndex[id] = employee;
    }
  }

  final attendanceByEmployee = <String, List<Map<String, dynamic>>>{};
  for (final item in filteredAttendance) {
    final employeeId = (item['karyawanId'] ?? '').toString();
    final employeeName = (item['nama'] ?? '').toString();
    final key = employeeId.isNotEmpty ? employeeId : employeeName;
    attendanceByEmployee.putIfAbsent(key, () => []).add(item);
  }

  final globalRows = <List<dynamic>>[];
  final detailRows = <List<dynamic>>[];
  final detailIds = <String>[];
  final sortedEmployees = [...filteredEmployees]
    ..sort((a, b) {
      final namaA = (a['nama'] ?? '').toString().toLowerCase();
      final namaB = (b['nama'] ?? '').toString().toLowerCase();

      return namaA.compareTo(namaB);
    });

  for (var i = 0; i < sortedEmployees.length; i++) {
    final employee = sortedEmployees[i];

    final employeeId = (employee['id'] ?? employee['karyawanId'] ?? '')
        .toString();

    final employeeName = (employee['nama'] ?? '-').toString();

    final records = employeeId.isNotEmpty
        ? attendanceByEmployee[employeeId] ?? const []
        : attendanceByEmployee[employeeName] ?? const [];

    Map<String, dynamic>? latestRecord;
    for (final record in records) {
      final recordDate = (record['tanggal'] as Timestamp?)?.toDate();
      final currentDate = (latestRecord?['tanggal'] as Timestamp?)?.toDate();
      if (recordDate == null) continue;
      if (latestRecord == null ||
          currentDate == null ||
          recordDate.isAfter(currentDate)) {
        latestRecord = record;
      }
    }

    final jabatan = _resolveHistoricalJabatan(latestRecord ?? employee);

    // Status hadir dan ganti sama-sama dihitung sebagai hadir.
    final hadir = records.where((item) {
      final status = (item['status'] ?? '').toString().trim().toLowerCase();

      return status == 'hadir' || status == 'ganti';
    }).length;

    // Status ganti tetap dihitung terpisah untuk kolom Ganti.
    final ganti = records.where((item) {
      final status = (item['status'] ?? '').toString().trim().toLowerCase();

      return status == 'ganti';
    }).length;

    final absen = records.where((item) {
      final status = (item['status'] ?? '').toString().trim().toLowerCase();

      return status == 'absen' || status == 'alpha' || status == 'alpa';
    }).length;

    final gaji = employee['gaji'] is num
        ? (employee['gaji'] as num).toDouble()
        : double.tryParse(
                (employee['gaji'] ?? '0').toString().replaceAll(',', ''),
              ) ??
              0.0;

    // Gaji dihitung berdasarkan jumlah hadir + ganti.
    final totalGaji = hadir * gaji;

    globalRows.add([
      i + 1,
      employeeName,
      jabatan,
      hadir,
      ganti,
      absen,
      gaji,
      totalGaji,
    ]);
  }

  final sortedAttendance = [...filteredAttendance]
    ..sort((a, b) {
      final first =
          (a['tanggal'] as Timestamp?)?.toDate() ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final second =
          (b['tanggal'] as Timestamp?)?.toDate() ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return second.compareTo(first);
    });

  for (var i = 0; i < sortedAttendance.length; i++) {
    final item = sortedAttendance[i];
    final attendanceId = (item['id'] ?? '').toString();
    detailIds.add(attendanceId);

    final employeeId = (item['karyawanId'] ?? '').toString();
    final employee = employeeId.isNotEmpty ? employeeIndex[employeeId] : null;
    final nama = (item['nama'] ?? employee?['nama'] ?? '-').toString();
    final jabatan = _normalizeJabatan(
      item['jabatan'] ??
          item['devisi'] ??
          item['divisi'] ??
          employee?['jabatan'] ??
          employee?['devisi'] ??
          employee?['divisi'] ??
          '-',
    );
    final tanggal = (item['tanggal'] as Timestamp?)?.toDate();
    final jamMasuk = (item['jamMasuk'] as Timestamp?)?.toDate();
    final jamKeluar = (item['jamPulang'] as Timestamp?)?.toDate();
    final lokasiMap = (item['lokasiMasuk'] is Map)
        ? item['lokasiMasuk'] as Map<String, dynamic>
        : (item['lokasiPulang'] is Map)
        ? item['lokasiPulang'] as Map<String, dynamic>
        : <String, dynamic>{};
    final latitude = lokasiMap['latitude'];
    final longitude = lokasiMap['longitude'];
    final lokasi = (latitude == null || longitude == null)
        ? 'Belum ada lokasi'
        : '$latitude, $longitude';

    detailRows.add([
      i + 1,
      nama,
      jabatan,
      tanggal != null
          ? DateFormat('EEEE, dd MMM yyyy', 'id_ID').format(tanggal)
          : '-',
      jamMasuk != null ? DateFormat('HH:mm').format(jamMasuk) : '-',
      jamKeluar != null ? DateFormat('HH:mm').format(jamKeluar) : '-',
      lokasi,
    ]);
  }

  return {
    'globalHeaders': globalLaporanHeaders,
    'globalRows': globalRows,
    'detailHeaders': detailLaporanHeaders,
    'detailRows': detailRows,
    'detailIds': detailIds,
  };
}

List<excel.CellValue> _toExcelRow(List<dynamic> values) {
  return values.map<excel.CellValue>((value) {
    if (value == null) {
      return excel.TextCellValue('');
    }
    if (value is int) {
      return excel.IntCellValue(value);
    }
    if (value is double) {
      return excel.DoubleCellValue(value);
    }
    if (value is bool) {
      return excel.TextCellValue(value ? 'TRUE' : 'FALSE');
    }
    if (value is DateTime) {
      return excel.DateCellValue.fromDateTime(value);
    }
    return excel.TextCellValue(value.toString());
  }).toList();
}

Future<String?> downloadLaporanExcel({
  required List<Map<String, dynamic>> employees,
  required List<Map<String, dynamic>> attendance,
}) async {
  final report = buildLaporanReport(
    employees: employees,
    attendance: attendance,
  );
  final excelFile = excel.Excel.createExcel();

  final globalSheet = excelFile['Laporan Global'];
  globalSheet.appendRow(_toExcelRow(report['globalHeaders'] as List<dynamic>));
  for (final row in report['globalRows'] as List<List<dynamic>>) {
    globalSheet.appendRow(_toExcelRow(row));
  }

  final detailSheet = excelFile['Laporan Detail'];
  detailSheet.appendRow(_toExcelRow(report['detailHeaders'] as List<dynamic>));
  for (final row in report['detailRows'] as List<List<dynamic>>) {
    detailSheet.appendRow(_toExcelRow(row));
  }

  final bytes = excelFile.save();
  if (bytes == null) return null;

  final dir = await getApplicationDocumentsDirectory();
  final fileName =
      'laporan_absensi_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.xlsx';
  final file = File('${dir.path}/$fileName');
  await file.writeAsBytes(bytes);
  return file.path;
}
