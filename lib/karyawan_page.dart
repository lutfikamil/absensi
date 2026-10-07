import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'activation_email.dart';
import 'access_roles.dart';
import 'laporan/laporan_page.dart';

enum SortOption { namaAsc, namaDesc, jabatanAsc, jabatanDesc }

class KaryawanPage extends StatefulWidget {
  const KaryawanPage({super.key});

  @override
  State<KaryawanPage> createState() => _KaryawanPageState();
}

class _KaryawanPageState extends State<KaryawanPage> {
  bool _processing = false;
  SortOption _sort = SortOption.namaAsc;

  Future<String> _createExcel(
    List<DocumentSnapshot<Map<String, dynamic>>> docs,
  ) async {
    final excelLib = Excel.createExcel();
    final sheet = excelLib['Karyawan'];

    // Header using cell assignments
    final headers = [
      'ID',
      'Nama',
      'Email',
      'NoHp',
      'Jabatan',
      'Gaji',
      'Status',
    ];
    String colLetter(int col) {
      var s = '';
      var n = col + 1;
      while (n > 0) {
        final rem = (n - 1) % 26;
        s = String.fromCharCode(65 + rem) + s;
        n = (n - 1) ~/ 26;
      }
      return s;
    }

    for (var c = 0; c < headers.length; c++) {
      final cell = '${colLetter(c)}1';
      sheet.cell(CellIndex.indexByString(cell)).value = TextCellValue(
        headers[c],
      );
    }

    for (var r = 0; r < docs.length; r++) {
      final d = docs[r];
      final data = d.data() ?? <String, dynamic>{};
      final values = [
        d.id,
        data['nama'] ?? '',
        data['email'] ?? '',
        data['noHp'] ?? '',
        data['jabatan'] ?? '',
        data['gaji']?.toString() ?? '',
        data['status'] ?? '',
      ];
      for (var c = 0; c < values.length; c++) {
        final cell = '${colLetter(c)}${r + 2}';
        sheet.cell(CellIndex.indexByString(cell)).value = TextCellValue(
          values[c].toString(),
        );
      }
    }

    final bytes = excelLib.save();
    if (bytes == null) throw StateError('Gagal membuat file Excel.');
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}/karyawan_${DateTime.now().millisecondsSinceEpoch}.xlsx',
    );
    await file.writeAsBytes(bytes);
    return file.path;
  }

  Future<void> _exportExcel(BuildContext context) async {
    setState(() => _processing = true);
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('karyawan')
          .orderBy('nama')
          .get();
      final path = await _createExcel(snapshot.docs);
      await SharePlus.instance.share(
        ShareParams(files: [XFile(path)], text: 'Export data karyawan'),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Export gagal: $e')));
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> _importExcel(BuildContext context) async {
    setState(() => _processing = true);
    try {
      // FilePicker.pickFiles returns a List<PlatformFile> in file_picker v13.
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
      );
      if (picked.isEmpty) return;
      final file = picked.first;
      final path = file.path;
      if (path == null) throw StateError('Gagal membaca file yang dipilih.');
      final bytes = await File(path).readAsBytes();
      final excelLib = Excel.decodeBytes(bytes);
      final sheet = excelLib.tables[excelLib.tables.keys.first];
      if (sheet == null) throw StateError('Sheet tidak ditemukan.');

      final batch = FirebaseFirestore.instance.batch();
      for (var i = 1; i < sheet.maxRows; i++) {
        final row = sheet.row(i);
        if (row.isEmpty) continue;
        final id = row.isNotEmpty ? row[0]?.value?.toString() ?? '' : '';
        final nama = row.length > 1 ? row[1]?.value?.toString() ?? '' : '';
        final email = row.length > 2 ? row[2]?.value?.toString() ?? '' : '';
        final noHp = row.length > 3 ? row[3]?.value?.toString() ?? '' : '';
        final jabatan = row.length > 4 ? row[4]?.value?.toString() ?? '' : '';
        final gaji = row.length > 5
            ? double.tryParse(row[5]?.value?.toString() ?? '') ?? 0
            : 0;
        final status = row.length > 6
            ? row[6]?.value?.toString() ?? employeeStatusPendingActivation
            : employeeStatusPendingActivation;

        final ref = id.isNotEmpty
            ? FirebaseFirestore.instance.collection('karyawan').doc(id)
            : FirebaseFirestore.instance.collection('karyawan').doc();
        batch.set(ref, {
          'nama': nama,
          'email': email,
          'noHp': noHp,
          'jabatan': jabatan,
          'gaji': gaji,
          'status': status,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await batch.commit();
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Import selesai')));
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Import gagal: $e')));
      }
    } finally {
      if (mounted) setState(() => _processing = false);
    }
  }

  Future<void> openForm(
    BuildContext context, [
    DocumentSnapshot<Map<String, dynamic>>? doc,
  ]) async {
    await showDialog(
      context: context,
      builder: (_) => KaryawanFormDialog(doc: doc),
    );
  }

  Future<void> toggleStatus(
    BuildContext context,
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    final current = isEmployeeActive(doc.data()?['status']?.toString());
    await doc.reference.update({
      'status': current ? 'nonaktif' : employeeStatusActive,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Karyawan'),
        actions: [
          IconButton(
            tooltip: 'Import dari Excel',
            onPressed: _processing ? null : () => _importExcel(context),
            icon: const Icon(Icons.file_upload),
          ),
          IconButton(
            tooltip: 'Export ke Excel',
            onPressed: _processing ? null : () => _exportExcel(context),
            icon: const Icon(Icons.file_download),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('karyawan').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = [...snapshot.data!.docs];

          // Client-side sorting based on selected option
          docs.sort((a, b) {
            final ad = a.data();
            final bd = b.data();

            String aVal() {
              switch (_sort) {
                case SortOption.namaAsc:
                case SortOption.namaDesc:
                  return (ad['nama'] ?? '').toString();
                case SortOption.jabatanAsc:
                case SortOption.jabatanDesc:
                  return (ad['jabatan'] ?? ad['devisi'] ?? '').toString();
              }
              //  return '';
            }

            String bVal() {
              switch (_sort) {
                case SortOption.namaAsc:
                case SortOption.namaDesc:
                  return (bd['nama'] ?? '').toString();
                case SortOption.jabatanAsc:
                case SortOption.jabatanDesc:
                  return (bd['jabatan'] ?? bd['devisi'] ?? '').toString();
              }
              //  return '';
            }

            final cmp = aVal().toLowerCase().compareTo(bVal().toLowerCase());
            if (_sort == SortOption.namaDesc ||
                _sort == SortOption.jabatanDesc) {
              return -cmp;
            }
            return cmp;
          });

          Widget sortControls() {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  const Text('Urutkan:'),
                  const SizedBox(width: 12),
                  DropdownButton<SortOption>(
                    value: _sort,
                    onChanged: (v) {
                      if (v != null) setState(() => _sort = v);
                    },
                    items: const [
                      DropdownMenuItem(
                        value: SortOption.namaAsc,
                        child: Text('Nama A–Z'),
                      ),
                      DropdownMenuItem(
                        value: SortOption.namaDesc,
                        child: Text('Nama Z–A'),
                      ),
                      DropdownMenuItem(
                        value: SortOption.jabatanAsc,
                        child: Text('Divisi A–Z'),
                      ),
                      DropdownMenuItem(
                        value: SortOption.jabatanDesc,
                        child: Text('Divisi Z–A'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }

          if (docs.isEmpty) {
            return const Center(child: Text('Belum ada karyawan.'));
          }

          return Column(
            children: [
              sortControls(),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: docs.length,
                  itemBuilder: (context, i) {
                    final d = docs[i];
                    final data = d.data();
                    final status =
                        data['status']?.toString() ??
                        employeeStatusPendingActivation;
                    final aktif = isEmployeeActive(status);
                    final menungguAktivasi =
                        status == employeeStatusPendingActivation;
                    final statusLabel = aktif
                        ? 'Aktif'
                        : menungguAktivasi
                        ? 'Menunggu aktivasi'
                        : 'Nonaktif';
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(
                            (data['nama'] ?? '?')
                                .toString()
                                .substring(0, 1)
                                .toUpperCase(),
                          ),
                        ),
                        title: Text(data['nama'] ?? '-'),
                        subtitle: Text(
                          '${data['jabatan'] ?? '-'} • $statusLabel\nKode akses: ${d.id}',
                        ),
                        isThreeLine: true,
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) async {
                            if (value == 'edit') openForm(context, d);
                            if (value == 'status') toggleStatus(context, d);
                            if (value == 'sendActivation') {
                              await sendActivationLink(context, d);
                            }
                          },
                          itemBuilder: (_) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit'),
                            ),
                            if (menungguAktivasi)
                              const PopupMenuItem(
                                value: 'sendActivation',
                                child: Text('Kirim link aktivasi'),
                              ),
                            if (!menungguAktivasi)
                              PopupMenuItem(
                                value: 'status',
                                child: Text(aktif ? 'Nonaktifkan' : 'Aktifkan'),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => openForm(context),
        icon: const Icon(Icons.person_add),
        label: const Text('Karyawan'),
      ),
    );
  }

  Future<void> sendActivationLink(
    BuildContext context,
    DocumentSnapshot<Map<String, dynamic>> employee,
  ) async {
    try {
      await ActivationEmail.send(employee.reference);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Link aktivasi masuk ke antrean email.'),
          ),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(_errorMessage(error))));
      }
    }
  }

  String _errorMessage(Object error) => error is FirebaseException
      ? error.message ?? 'Link aktivasi gagal dikirim.'
      : 'Link aktivasi gagal dikirim.';
}

class KaryawanFormDialog extends StatefulWidget {
  final DocumentSnapshot<Map<String, dynamic>>? doc;

  const KaryawanFormDialog({super.key, this.doc});

  @override
  State<KaryawanFormDialog> createState() => _KaryawanFormDialogState();
}

class _KaryawanFormDialogState extends State<KaryawanFormDialog> {
  late final TextEditingController nama;
  late final TextEditingController email;
  late final TextEditingController noHp;
  late final TextEditingController jabatan;
  late final TextEditingController gaji;
  late final List<String> customJabatanOptions;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final d = widget.doc?.data() ?? {};
    final currentJabatan = (d['jabatan'] ?? d['devisi'] ?? '').toString();
    customJabatanOptions = <String>[];
    if (currentJabatan.trim().isNotEmpty &&
        !daftarJabatan.contains(currentJabatan.trim())) {
      customJabatanOptions.add(currentJabatan.trim());
    }

    nama = TextEditingController(text: d['nama'] ?? '');
    email = TextEditingController(text: d['email'] ?? '');
    noHp = TextEditingController(text: d['noHp'] ?? '');
    jabatan = TextEditingController(text: currentJabatan);
    gaji = TextEditingController(text: '${d['gaji'] ?? ''}');
  }

  List<String> get _jabatanChoices =>
      <String>{...daftarJabatan, ...customJabatanOptions}.toList();

  void _rememberJabatanChoice(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return;
    if (!daftarJabatan.contains(trimmed) &&
        !customJabatanOptions.contains(trimmed)) {
      setState(() {
        customJabatanOptions.add(trimmed);
      });
    }
  }

  Future<void> save() async {
    if (nama.text.trim().isEmpty || email.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nama dan email wajib diisi untuk absensi mandiri.'),
        ),
      );
      return;
    }
    setState(() => saving = true);
    var employeeSaved = false;
    try {
      final ref =
          widget.doc?.reference ??
          FirebaseFirestore.instance.collection('karyawan').doc();

      final jabatanValue = jabatan.text.trim();
      if (jabatanValue.isNotEmpty) {
        _rememberJabatanChoice(jabatanValue);
      }

      await ref.set({
        'nama': nama.text.trim(),
        'email': email.text.trim().toLowerCase(),
        'noHp': noHp.text.trim(),
        'jabatan': jabatanValue,
        'devisi': jabatanValue,
        'divisi': jabatanValue,
        'gaji': double.tryParse(gaji.text.replaceAll(',', '.')) ?? 0,
        // A new employee only becomes active after they finish the activation
        // flow from the email link. Editing an existing employee preserves its
        // current status.
        'status':
            widget.doc?.data()?['status'] ?? employeeStatusPendingActivation,
        'createdAt':
            widget.doc?.data()?['createdAt'] ?? FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      employeeSaved = true;

      if (widget.doc == null) {
        await ActivationEmail.send(ref);
      }

      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_errorMessage(error, employeeSaved: employeeSaved)),
          ),
        );
        // Karyawan telah tersimpan walaupun antrean email gagal dibuat. Tutup
        // dialog agar owner tidak menekan Simpan lagi dan membuat data ganda.
        if (employeeSaved) Navigator.pop(context);
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  String _errorMessage(Object error, {required bool employeeSaved}) {
    if (error is FirebaseException && error.code == 'permission-denied') {
      return employeeSaved
          ? 'Karyawan sudah tersimpan, tetapi antrean link aktivasi ditolak. '
                'Login sebagai owner lalu deploy Firestore rules.'
          : 'Izin menyimpan karyawan ditolak. Pastikan Anda login sebagai owner.';
    }
    return employeeSaved
        ? 'Karyawan sudah tersimpan, tetapi link aktivasi gagal diantrikan.'
        : 'Karyawan atau link aktivasi gagal disimpan.';
  }

  @override
  void dispose() {
    nama.dispose();
    email.dispose();
    noHp.dispose();
    jabatan.dispose();
    gaji.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.doc == null ? 'Tambah Karyawan' : 'Edit Karyawan'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nama,
              decoration: const InputDecoration(labelText: 'Nama *'),
            ),
            TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email *'),
            ),
            TextField(
              controller: noHp,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'No. HP'),
            ),
            TextField(
              controller: jabatan,
              onChanged: _rememberJabatanChoice,
              decoration: InputDecoration(
                labelText: 'Jabatan / Divisi',
                hintText: 'Ketik manual atau pilih default',
                suffixIcon: PopupMenuButton<String>(
                  icon: const Icon(Icons.arrow_drop_down),
                  tooltip: 'Pilih jabatan default atau yang pernah dibuat',
                  onSelected: (value) {
                    setState(() {
                      jabatan.text = value;
                    });
                  },
                  itemBuilder: (context) => _jabatanChoices
                      .map(
                        (item) => PopupMenuItem<String>(
                          value: item,
                          child: Text(item),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
            TextField(
              controller: gaji,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Gaji pokok'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: saving ? null : save,
          child: saving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}
