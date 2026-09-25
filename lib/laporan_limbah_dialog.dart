import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class LimbahReportDialog extends StatefulWidget {
  const LimbahReportDialog({super.key});

  @override
  State<LimbahReportDialog> createState() => _LimbahReportDialogState();
}

class _LimbahReportDialogState extends State<LimbahReportDialog> {
  final _formKey = GlobalKey<FormState>();
  final _tanggalController = TextEditingController(
    text: DateFormat('yyyy-MM-dd').format(DateTime.now()),
  );
  final _nasiController = TextEditingController();
  final _laukController = TextEditingController();
  final _sayurController = TextEditingController();
  String _autoName = 'User';

  Future<String> _resolveCurrentReporterName() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return 'Admin';
    }

    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final userData = userDoc.data();
      final karyawanId = (userData?['karyawanId'] ?? '').toString();

      if (karyawanId.isNotEmpty) {
        final karyawanDoc = await FirebaseFirestore.instance
            .collection('karyawan')
            .doc(karyawanId)
            .get();
        final karyawanName = (karyawanDoc.data()?['nama'] ?? '').toString();
        if (karyawanName.isNotEmpty) {
          return karyawanName;
        }
      }

      final profileName =
          (userData?['nama'] ?? user.displayName ?? '').toString();
      if (profileName.isNotEmpty) {
        return profileName;
      }

      return user.email?.split('@').first ?? 'Admin';
    } catch (_) {
      return user.displayName ?? user.email?.split('@').first ?? 'Admin';
    }
  }

  @override
  void initState() {
    super.initState();
    _initializeName();
  }

  Future<void> _initializeName() async {
    _autoName = await _resolveCurrentReporterName();
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _tanggalController.dispose();
    _nasiController.dispose();
    _laukController.dispose();
    _sayurController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Laporan Limbah Makanan'),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: _autoName,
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
                controller: _nasiController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration:
                    const InputDecoration(labelText: 'Limbah nasi (kg)'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Limbah nasi wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _laukController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration:
                    const InputDecoration(labelText: 'Limbah lauk (kg)'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Limbah lauk wajib diisi';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _sayurController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration:
                    const InputDecoration(labelText: 'Limbah sayur (kg)'),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Limbah sayur wajib diisi';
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
          onPressed: () => Navigator.pop(context, null),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              final tanggal = DateTime.parse(_tanggalController.text);
              final nasi =
                  double.tryParse(_nasiController.text.replaceAll(',', '.')) ??
                      0;
              final lauk =
                  double.tryParse(_laukController.text.replaceAll(',', '.')) ??
                      0;
              final sayur =
                  double.tryParse(_sayurController.text.replaceAll(',', '.')) ??
                      0;

              Navigator.pop(context, {
                'tanggal': tanggal,
                'nama': _autoName,
                'limbahNasi': nasi,
                'limbahLauk': lauk,
                'limbahSayur': sayur,
                'totalLimbah': nasi + lauk + sayur,
              });
            }
          },
          child: const Text('Simpan'),
        ),
      ],
    );
  }
}
