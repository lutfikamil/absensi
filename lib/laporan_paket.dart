import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class PaketReportDialog extends StatefulWidget {
  final String? initialName;
  final String? employeeId;
  final String? jabatan;

  const PaketReportDialog({
    super.key,
    this.initialName,
    this.employeeId,
    this.jabatan,
  });

  @override
  State<PaketReportDialog> createState() => _PaketReportDialogState();
}

class _PaketReportDialogState extends State<PaketReportDialog> {
  final _formKey = GlobalKey<FormState>();
  final _tanggalController = TextEditingController(
    text: DateFormat('yyyy-MM-dd').format(DateTime.now()),
  );
  final _kurangController = TextEditingController();
  final _lebihController = TextEditingController();
  final _keteranganController = TextEditingController();
  bool _saving = false;

  Future<String> _resolveCurrentReporterName() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (widget.initialName != null && widget.initialName!.trim().isNotEmpty) {
      return widget.initialName!.trim();
    }

    if (currentUser == null) {
      return 'Admin';
    }

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();
      final userData = userDoc.data();
      final userName =
          (userData?['nama'] ?? currentUser.displayName ?? '').toString();
      if (userName.trim().isNotEmpty) {
        return userName.trim();
      }

      final karyawanId = (userData?['karyawanId'] ?? '').toString();
      if (karyawanId.isNotEmpty) {
        final karyawanDoc = await FirebaseFirestore.instance
            .collection('karyawan')
            .doc(karyawanId)
            .get();
        final karyawanName = (karyawanDoc.data()?['nama'] ?? '').toString();
        if (karyawanName.trim().isNotEmpty) {
          return karyawanName.trim();
        }
      }

      final emailPrefix = currentUser.email?.split('@').first ?? 'Admin';
      return emailPrefix;
    } catch (_) {
      return currentUser.displayName ??
          currentUser.email?.split('@').first ??
          'Admin';
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final tanggal = DateTime.parse(_tanggalController.text);
      final kurang =
          double.tryParse(_kurangController.text.replaceAll(',', '.')) ?? 0;
      final lebih =
          double.tryParse(_lebihController.text.replaceAll(',', '.')) ?? 0;
      final keterangan = _keteranganController.text.trim();
      final nama = await _resolveCurrentReporterName();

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

      final doc = {
        'tanggal': Timestamp.fromDate(tanggal),
        'nama': nama,
        'kurang': kurang,
        'lebih': lebih,
        'keterangan': keterangan,
        'karyawanId': widget.employeeId,
        'jabatan': widget.jabatan,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance.collection('laporan_paket').add(doc);

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Laporan paket berhasil disimpan.')),
        );
      }
    } catch (e, st) {
      debugPrint('Gagal menyimpan laporan paket: $e');
      debugPrintStack(stackTrace: st);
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
    _tanggalController.dispose();
    _kurangController.dispose();
    _lebihController.dispose();
    _keteranganController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _resolveCurrentReporterName(),
      builder: (context, snapshot) {
        final nama = snapshot.data ?? 'Admin';

        return AlertDialog(
          title: const Text('Laporan Paket Makanan'),
          content: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextFormField(
                    initialValue: nama,
                    readOnly: true,
                    decoration: const InputDecoration(labelText: 'Nama'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _tanggalController,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Tanggal',
                      suffixIcon: Icon(Icons.calendar_today_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _kurangController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Kurang'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _lebihController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Lebih'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _keteranganController,
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Keterangan'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Keterangan wajib diisi';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: _saving ? null : () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: _saving
                  ? null
                  : () {
                      if (_formKey.currentState!.validate()) {
                        _save();
                      }
                    },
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
      },
    );
  }
}

class PaketReportTable extends StatelessWidget {
  final List<Map<String, dynamic>> data;

  const PaketReportTable({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final rows = data.asMap().entries.map((entry) {
      final index = entry.key;
      final item = entry.value;
      final tanggal =
          (item['tanggal'] as Timestamp?)?.toDate() ?? DateTime.now();
      final kurang = (item['kurang'] is num)
          ? (item['kurang'] as num).toDouble()
          : double.tryParse((item['kurang'] ?? '0').toString()) ?? 0.0;
      final lebih = (item['lebih'] is num)
          ? (item['lebih'] as num).toDouble()
          : double.tryParse((item['lebih'] ?? '0').toString()) ?? 0.0;
      final keterangan = (item['keterangan'] ?? '-').toString();

      return [
        index + 1,
        tanggal,
        (item['nama'] ?? '-').toString(),
        kurang,
        lebih,
        keterangan,
      ];
    }).toList();

    const headers = [
      'No',
      'Tanggal',
      'Nama',
      'Kurang',
      'Lebih',
      'Keterangan',
    ];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns:
              headers.map((header) => DataColumn(label: Text(header))).toList(),
          rows: rows
              .map(
                (row) => DataRow(
                  cells: row
                      .map(
                        (value) => DataCell(
                          Text(
                            value is DateTime
                                ? DateFormat('dd MMM yyyy', 'id_ID')
                                    .format(value)
                                : value.toString(),
                          ),
                        ),
                      )
                      .toList(),
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}
