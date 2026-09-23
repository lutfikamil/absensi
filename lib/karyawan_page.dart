import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'activation_email.dart';
import 'laporan_page.dart';

class KaryawanPage extends StatelessWidget {
  const KaryawanPage({super.key});

  Future<void> openForm(BuildContext context,
      [DocumentSnapshot<Map<String, dynamic>>? doc]) async {
    await showDialog(
      context: context,
      builder: (_) => KaryawanFormDialog(doc: doc),
    );
  }

  Future<void> deactivate(
      BuildContext context, DocumentSnapshot<Map<String, dynamic>> doc) async {
    final current = (doc.data()?['status'] ?? 'aktif') == 'aktif';
    await doc.reference.update({'status': current ? 'nonaktif' : 'aktif'});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('karyawan')
            .orderBy('nama')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text('Belum ada karyawan.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final d = docs[i];
              final data = d.data();
              final aktif = data['status'] == 'aktif';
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
                      '${data['jabatan'] ?? '-'} • ${aktif ? 'Aktif' : 'Nonaktif'}\nKode akses: ${d.id}'),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'edit') openForm(context, d);
                      if (value == 'status') deactivate(context, d);
                      if (value == 'sendActivation') {
                        await sendActivationLink(context, d);
                      }
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
                      if (aktif)
                        const PopupMenuItem(
                          value: 'sendActivation',
                          child: Text('Kirim link aktivasi'),
                        ),
                      PopupMenuItem(
                        value: 'status',
                        child: Text(aktif ? 'Nonaktifkan' : 'Aktifkan'),
                      ),
                    ],
                  ),
                ),
              );
            },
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
              content: Text('Link aktivasi masuk ke antrean email.')),
        );
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_errorMessage(error))),
        );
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
  String? selectedJabatan;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final d = widget.doc?.data() ?? {};
    final currentJabatan = (d['jabatan'] ?? '').toString();
    nama = TextEditingController(text: d['nama'] ?? '');
    email = TextEditingController(text: d['email'] ?? '');
    noHp = TextEditingController(text: d['noHp'] ?? '');
    jabatan = TextEditingController(text: currentJabatan);
    selectedJabatan =
        daftarJabatan.contains(currentJabatan) ? currentJabatan : null;
    gaji = TextEditingController(text: '${d['gaji'] ?? ''}');
  }

  Future<void> save() async {
    if (nama.text.trim().isEmpty || email.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Nama dan email wajib diisi untuk absensi mandiri.')),
      );
      return;
    }
    setState(() => saving = true);
    var employeeSaved = false;
    try {
      final ref = widget.doc?.reference ??
          FirebaseFirestore.instance.collection('karyawan').doc();

      await ref.set({
        'nama': nama.text.trim(),
        'email': email.text.trim().toLowerCase(),
        'noHp': noHp.text.trim(),
        'jabatan': jabatan.text.trim(),
        'gaji': double.tryParse(gaji.text.replaceAll(',', '.')) ?? 0,
        'status': widget.doc?.data()?['status'] ?? 'aktif',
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
            DropdownButtonFormField<String>(
              initialValue: selectedJabatan,
              decoration: const InputDecoration(labelText: 'Jabatan'),
              items: daftarJabatan
                  .map(
                    (item) => DropdownMenuItem<String>(
                      value: item,
                      child: Text(item),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value == null) return;
                setState(() {
                  selectedJabatan = value;
                  jabatan.text = value;
                });
              },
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
