import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'dashboard_page.dart';
import 'karyawan_page.dart';
import 'absensi_page.dart';
import 'riwayat_page.dart';
import 'laporan_page.dart';
import 'pengaturan_page.dart';

class OwnerHomePage extends StatefulWidget {
  const OwnerHomePage({super.key});

  @override
  State<OwnerHomePage> createState() => OwnerHomePageState();
}

class OwnerHomePageState extends State<OwnerHomePage> {
  int index = 0;

  final pages = const [
    DashboardPage(),
    KaryawanPage(),
    AbsensiPage(),
    RiwayatPage(),
    LaporanPage(),
    PengaturanPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Absensi Relawan'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            onPressed: () => FirebaseAuth.instance.signOut(),
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) => setState(() => index = value),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
          NavigationDestination(
              icon: Icon(Icons.people_outline), label: 'Karyawan'),
          NavigationDestination(
              icon: Icon(Icons.fingerprint), label: 'Absensi'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Riwayat'),
          NavigationDestination(
              icon: Icon(Icons.assessment_outlined), label: 'Laporan'),
          NavigationDestination(
              icon: Icon(Icons.settings), label: 'Pengaturan'),
        ],
      ),
    );
  }
}

class StaffHomePage extends StatefulWidget {
  const StaffHomePage({super.key});

  @override
  State<StaffHomePage> createState() => _StaffHomePageState();
}

class _StaffHomePageState extends State<StaffHomePage> {
  int index = 0;

  final pages = const [
    DashboardPage(),
    AbsensiPage(),
    LaporanPage(),
    PengaturanPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff - Absensi'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.logout),
          )
        ],
      ),
      body: pages[index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (value) => setState(() => index = value),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard_outlined), label: 'Dashboard'),
          NavigationDestination(
              icon: Icon(Icons.fingerprint), label: 'Absensi'),
          NavigationDestination(
              icon: Icon(Icons.assessment_outlined), label: 'Laporan'),
          NavigationDestination(
              icon: Icon(Icons.settings), label: 'Pengaturan'),
        ],
      ),
    );
  }
}

class EmployeeHomePage extends StatelessWidget {
  final String karyawanId;
  const EmployeeHomePage({super.key, required this.karyawanId});

  bool _isOmprengRole(String? jabatan) {
    final value = (jabatan ?? '').trim().toLowerCase();
    return value == 'ompreng' || value == 'koor ompreng';
  }

  bool _isPemorsianRole(String? jabatan) {
    final value = (jabatan ?? '').trim().toLowerCase();
    return value == 'pemorsian' || value == 'koor pemorsian';
  }

  Future<void> _open(
    BuildContext context,
    DocumentSnapshot<Map<String, dynamic>> employee,
    AttendanceType type,
  ) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => AttendanceProofSheet(employee: employee, type: type),
      );

  Future<void> _openLimbahForm(
    BuildContext context,
    DocumentSnapshot<Map<String, dynamic>> employee,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (_) => LimbahReportDialog(employee: employee),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Absensi Saya'), actions: [
          IconButton(
              tooltip: 'Keluar',
              onPressed: () => FirebaseAuth.instance.signOut(),
              icon: const Icon(Icons.logout)),
        ]),
        body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('karyawan')
              .doc(karyawanId)
              .snapshots(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final employee = snapshot.data!;
            final data = employee.data();
            if (!employee.exists || data?['status'] != 'aktif') {
              return const Center(
                  child: Text('Akun relawan tidak aktif. Hubungi owner.'));
            }

            final isOmpreng = _isOmprengRole(data?['jabatan']?.toString());
            final isPemorsian = _isPemorsianRole(data?['jabatan']?.toString());

            return ListView(padding: const EdgeInsets.all(16), children: [
              Text('Halo, ${data?['nama'] ?? 'Relawan'}',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              const Text(
                  'Ambil foto dan lokasi GPS untuk mengisi absensi mandiri.'),
              const SizedBox(height: 20),
              FilledButton.icon(
                  onPressed: () =>
                      _open(context, employee, AttendanceType.masuk),
                  icon: const Icon(Icons.login),
                  label: const Text('ABSEN MASUK')),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                  onPressed: () =>
                      _open(context, employee, AttendanceType.pulang),
                  icon: const Icon(Icons.logout),
                  label: const Text('ABSEN PULANG')),
              if (isOmpreng) ...[
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 8),
                Text(
                  'Laporan Limbah',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  'Catat sisa makanan apabila ada limbah nasi, lauk, atau sayur.',
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => _openLimbahForm(context, employee),
                  icon: const Icon(Icons.restaurant_outlined),
                  label: const Text('INPUT LIMBAH'),
                ),
              ],
              if (isPemorsian) ...[
                const SizedBox(height: 20),
                const Divider(),
                const SizedBox(height: 8),
                Text(
                  'Laporan Paket Makanan',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Catat kekurangan atau kelebihan paket makanan beserta keterangannya.',
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => PaketReportDialog(employee: employee),
                  ),
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: const Text('INPUT PAKET'),
                ),
              ],
            ]);
          },
        ),
      );
}

class PaketReportDialog extends StatefulWidget {
  final DocumentSnapshot<Map<String, dynamic>> employee;

  const PaketReportDialog({super.key, required this.employee});

  @override
  State<PaketReportDialog> createState() => _PaketReportDialogState();
}

class _PaketReportDialogState extends State<PaketReportDialog> {
  final _kurangController = TextEditingController();
  final _lebihController = TextEditingController();
  final _keteranganController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _saving = false;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final employee = widget.employee.data() ?? <String, dynamic>{};
      final nama = (employee['nama'] ?? 'Relawan').toString();
      final jabatan = (employee['jabatan'] ?? '').toString();
      final tanggal = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
      );
      final dateKey = DateFormat('yyyy-MM-dd').format(_selectedDate);

      final kurang =
          double.tryParse(_kurangController.text.replaceAll(',', '.')) ?? 0;
      final lebih =
          double.tryParse(_lebihController.text.replaceAll(',', '.')) ?? 0;
      final keterangan = _keteranganController.text.trim();

      if ((kurang == 0 && lebih == 0) || keterangan.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Isi jumlah kurang/lebih dan keterangan terlebih dahulu.'),
            ),
          );
        }
        return;
      }

      final ref = FirebaseFirestore.instance
          .collection('laporan_paket')
          .doc('${widget.employee.id}_$dateKey');

      await ref.set({
        'karyawanId': widget.employee.id,
        'nama': nama,
        'jabatan': jabatan,
        'tanggal': Timestamp.fromDate(tanggal),
        'tanggalKey': dateKey,
        'kurang': kurang,
        'lebih': lebih,
        'keterangan': keterangan,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Laporan paket berhasil disimpan.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan laporan paket.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _kurangController.dispose();
    _lebihController.dispose();
    _keteranganController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Laporan Paket Makanan'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Karyawan: ${widget.employee.data()?['nama'] ?? '-'}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Tanggal',
                  border: OutlineInputBorder(),
                ),
                child: Text(
                  DateFormat('dd MMM yyyy', 'id_ID').format(_selectedDate),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _kurangController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Kurang',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _lebihController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Lebih',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _keteranganController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Keterangan',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}

class LimbahReportDialog extends StatefulWidget {
  final DocumentSnapshot<Map<String, dynamic>> employee;

  const LimbahReportDialog({super.key, required this.employee});

  @override
  State<LimbahReportDialog> createState() => _LimbahReportDialogState();
}

class _LimbahReportDialogState extends State<LimbahReportDialog> {
  final _nasiController = TextEditingController();
  final _laukController = TextEditingController();
  final _sayurController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _saving = false;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final employee = widget.employee.data() ?? <String, dynamic>{};
      final nama = (employee['nama'] ?? 'Relawan').toString();
      final jabatan = (employee['jabatan'] ?? '').toString();
      final dateKey = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final ref = FirebaseFirestore.instance
          .collection('laporan_limbah')
          .doc('${widget.employee.id}_$dateKey');

      await ref.set({
        'karyawanId': widget.employee.id,
        'nama': nama,
        'jabatan': jabatan,
        'tanggal': Timestamp.fromDate(
          DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day),
        ),
        'tanggalKey': dateKey,
        'limbahNasi':
            double.tryParse(_nasiController.text.replaceAll(',', '.')) ?? 0,
        'limbahLauk':
            double.tryParse(_laukController.text.replaceAll(',', '.')) ?? 0,
        'limbahSayur':
            double.tryParse(_sayurController.text.replaceAll(',', '.')) ?? 0,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Laporan limbah berhasil disimpan.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menyimpan laporan limbah.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _nasiController.dispose();
    _laukController.dispose();
    _sayurController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Laporan Limbah'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Karyawan: ${widget.employee.data()?['nama'] ?? '-'}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Tanggal',
                  border: OutlineInputBorder(),
                ),
                child: Text(
                    DateFormat('dd MMM yyyy', 'id_ID').format(_selectedDate)),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nasiController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Limbah nasi (kg)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _laukController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Limbah lauk (kg)',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _sayurController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Limbah sayur (kg)',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _saving ? null : _save,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}
