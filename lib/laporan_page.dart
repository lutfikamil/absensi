import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart' as excel;
import 'package:flutter/material.dart';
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

const List<String> globalLaporanHeaders = [
  'No',
  'Nama',
  'Jabatan',
  'Hadir',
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

List<Map<String, dynamic>> _filterEmployees({
  required List<Map<String, dynamic>> employees,
  required String searchQuery,
  String? jabatanFilter,
}) {
  final q = searchQuery.trim().toLowerCase();
  return employees.where((employee) {
    final nama = (employee['nama'] ?? '').toString().toLowerCase();
    final jabatan = _normalizeJabatan(
      employee['jabatan'] ?? employee['devisi'] ?? '',
    ).toLowerCase();

    final matchesQuery = q.isEmpty || nama.contains(q) || jabatan.contains(q);
    final matchesJabatan = jabatanFilter == null ||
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
          employee?['jabatan'] ??
          employee?['devisi'] ??
          '',
    ).toLowerCase();

    final matchesQuery = q.isEmpty || nama.contains(q) || jabatan.contains(q);
    final matchesJabatan = jabatanFilter == null ||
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
  final sortedEmployees = [...filteredEmployees]..sort((a, b) =>
      ((a['nama'] ?? '') as String)
          .toLowerCase()
          .compareTo(((b['nama'] ?? '') as String).toLowerCase()));

  for (var i = 0; i < sortedEmployees.length; i++) {
    final employee = sortedEmployees[i];
    final employeeId =
        (employee['id'] ?? employee['karyawanId'] ?? '').toString();
    final employeeName = (employee['nama'] ?? '-').toString();
    final jabatan = _normalizeJabatan(
      employee['jabatan'] ?? employee['devisi'] ?? '-',
    );
    final records = employeeId.isNotEmpty
        ? attendanceByEmployee[employeeId] ?? const []
        : attendanceByEmployee[employeeName] ?? const [];

    final hadir = records.where((item) {
      final status = (item['status'] ?? '').toString().toLowerCase();
      return status == 'hadir';
    }).length;
    final absen = records.where((item) {
      final status = (item['status'] ?? '').toString().toLowerCase();
      return status == 'absen' || status == 'alpha' || status == 'alpa';
    }).length;
    final gaji = (employee['gaji'] is num)
        ? (employee['gaji'] as num).toDouble()
        : double.tryParse((employee['gaji'] ?? '0').toString()) ?? 0.0;
    final totalGaji = hadir * gaji;

    globalRows.add([
      i + 1,
      employeeName,
      jabatan,
      hadir,
      absen,
      gaji,
      totalGaji,
    ]);
  }

  final sortedAttendance = [...filteredAttendance]..sort((a, b) {
      final first = (a['tanggal'] as Timestamp?)?.toDate() ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final second = (b['tanggal'] as Timestamp?)?.toDate() ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return second.compareTo(first);
    });

  for (var i = 0; i < sortedAttendance.length; i++) {
    final item = sortedAttendance[i];
    final employeeId = (item['karyawanId'] ?? '').toString();
    final employee = employeeId.isNotEmpty ? employeeIndex[employeeId] : null;
    final nama = (item['nama'] ?? employee?['nama'] ?? '-').toString();
    final jabatan = _normalizeJabatan(
      employee?['jabatan'] ?? employee?['devisi'] ?? item['jabatan'] ?? '-',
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
  final report =
      buildLaporanReport(employees: employees, attendance: attendance);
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

class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  bool _loading = true;
  bool _exporting = false;
  List<Map<String, dynamic>> _employees = [];
  List<Map<String, dynamic>> _attendance = [];
  final TextEditingController _searchController = TextEditingController();
  String? _selectedJabatanFilter = 'Semua';
  DateTime? _startDate;
  DateTime? _endDate;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final employeeSnapshots = await FirebaseFirestore.instance
          .collection('karyawan')
          .orderBy('nama')
          .get();
      final attendanceSnapshots = await FirebaseFirestore.instance
          .collection('absensi')
          .orderBy('tanggal', descending: true)
          .get();

      setState(() {
        _employees = employeeSnapshots.docs
            .map((doc) => {'id': doc.id, ...doc.data()})
            .toList();
        _attendance = attendanceSnapshots.docs
            .map((doc) => {'id': doc.id, ...doc.data()})
            .toList();
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memuat data laporan.')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: (isStart ? _startDate : _endDate) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;

    setState(() {
      if (isStart) {
        _startDate = picked;
      } else {
        _endDate = picked;
      }
      if (_startDate != null &&
          _endDate != null &&
          _startDate!.isAfter(_endDate!)) {
        final temp = _startDate;
        _startDate = _endDate;
        _endDate = temp;
      }
    });
  }

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _selectedJabatanFilter = 'Semua';
      _startDate = null;
      _endDate = null;
    });
  }

  Future<void> _downloadReport() async {
    if (_employees.isEmpty && _attendance.isEmpty) {
      return;
    }

    final searchQuery = _searchController.text;
    final filteredEmployees = _filterEmployees(
      employees: _employees,
      searchQuery: searchQuery,
      jabatanFilter: _selectedJabatanFilter,
    );
    final filteredAttendance = _filterAttendance(
      attendance: _attendance,
      employees: _employees,
      searchQuery: searchQuery,
      jabatanFilter: _selectedJabatanFilter,
      startDate: _startDate,
      endDate: _endDate,
    );

    setState(() => _exporting = true);
    try {
      final result = await downloadLaporanExcel(
        employees: filteredEmployees,
        attendance: filteredAttendance,
      );

      if (!mounted) return;
      if (result == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal membuat file Excel.')),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('File Excel tersimpan: $result')),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal mengunduh laporan Excel.')),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Widget _buildTable(List<String> headers, List<List<dynamic>> rows) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints:
              BoxConstraints(minWidth: MediaQuery.of(context).size.width - 64),
          child: DataTable(
            headingRowColor: WidgetStateProperty.resolveWith(
              (states) => Colors.blueGrey.shade50,
            ),
            dataRowMinHeight: 42,
            dataRowMaxHeight: 52,
            columnSpacing: 18,
            horizontalMargin: 12,
            columns: headers
                .map((header) => DataColumn(label: Text(header)))
                .toList(),
            rows: rows.asMap().entries.map((entry) {
              final index = entry.key;
              final row = entry.value;
              return DataRow(
                color: WidgetStateProperty.resolveWith((states) {
                  if (index.isEven) {
                    return Colors.white;
                  }
                  return Colors.grey.shade50;
                }),
                cells: row
                    .map((value) => DataCell(Text(value.toString())))
                    .toList(),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final report = buildLaporanReport(
      employees: _employees,
      attendance: _attendance,
      searchQuery: _searchController.text,
      jabatanFilter: _selectedJabatanFilter,
      startDate: _startDate,
      endDate: _endDate,
    );
    final globalHeaders = report['globalHeaders'] as List<String>;
    final globalRows = report['globalRows'] as List<List<dynamic>>;
    final detailHeaders = report['detailHeaders'] as List<String>;
    final detailRows = report['detailRows'] as List<List<dynamic>>;

    final primaryColor = Theme.of(context).primaryColor;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.grey.shade50,
        appBar: AppBar(
          title: const Text('Laporan Absensi'),
          backgroundColor: primaryColor,
          foregroundColor: Colors.white,
          actions: [
            IconButton(
              onPressed: _exporting ? null : _downloadReport,
              icon: const Icon(Icons.download_rounded),
              tooltip: 'Download Excel',
            ),
          ],
          bottom: TabBar(
            indicator: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: Colors.white.withValues(alpha: 0.18),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white70,
            tabs: const [
              Tab(text: 'Laporan Global'),
              Tab(text: 'Laporan Detail'),
            ],
          ),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Cari nama atau jabatan',
                          prefixIcon: const Icon(Icons.search),
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _selectedJabatanFilter,
                          items: [
                            'Semua',
                            ...daftarJabatan,
                          ]
                              .map((value) => DropdownMenuItem<String>(
                                    value: value,
                                    child: Text(value),
                                  ))
                              .toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _selectedJabatanFilter = value);
                          },
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(isStart: true),
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(
                          _startDate == null
                              ? 'Tanggal mulai'
                              : DateFormat('dd MMM yyyy').format(_startDate!),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickDate(isStart: false),
                        icon: const Icon(Icons.calendar_today_outlined),
                        label: Text(
                          _endDate == null
                              ? 'Tanggal akhir'
                              : DateFormat('dd MMM yyyy').format(_endDate!),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    TextButton.icon(
                      onPressed: _resetFilters,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Reset'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: TabBarView(
                    children: [
                      SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 12),
                            _buildTable(globalHeaders, globalRows),
                          ],
                        ),
                      ),
                      SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 12),
                            _buildTable(detailHeaders, detailRows),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
