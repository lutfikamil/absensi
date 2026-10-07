import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class RiwayatPage extends StatefulWidget {
  const RiwayatPage({super.key});

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

class _RiwayatPageState extends State<RiwayatPage> {
  DateTime selectedDate = DateTime.now();

  String get dateKey => DateFormat('yyyy-MM-dd').format(selectedDate);

  Future<void> pickDate() async {
    final result = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (result != null) setState(() => selectedDate = result);
  }

  String formatTime(dynamic value) {
    if (value is Timestamp) {
      return DateFormat('HH:mm').format(value.toDate());
    }
    return '-';
  }

  Future<String?> _resolveOwnKaryawanId() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || uid.isEmpty) return null;

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    final role = (userDoc.data()?['role'] ?? '').toString();
    if (role.trim().toLowerCase() != 'karyawan') {
      return null;
    }

    final id = (userDoc.data()?['karyawanId'] ?? '').toString().trim();
    return id.isEmpty ? null : id;
  }

  Future<void> showEvidence(Map<String, dynamic> attendance) async {
    await showDialog<void>(
      context: context,
      builder: (context) {
        Widget evidence(String title, String photoField, String locationField) {
          final location = attendance[locationField] as Map<String, dynamic>?;
          final photoUrl = attendance[photoField] as String?;
          final latitude = location?['latitude'];
          final longitude = location?['longitude'];
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleSmall),
                if (photoUrl != null) ...[
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      photoUrl,
                      height: 160,
                      fit: BoxFit.cover,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  latitude == null || longitude == null
                      ? 'Bukti belum tersedia'
                      : 'GPS: $latitude, $longitude',
                ),
              ],
            ),
          );
        }

        return AlertDialog(
          title: Text('Bukti ${attendance['nama'] ?? 'absensi'}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                evidence('Masuk', 'fotoMasukUrl', 'lokasiMasuk'),
                evidence('Pulang', 'fotoPulangUrl', 'lokasiPulang'),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('History Absensi')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: OutlinedButton.icon(
              onPressed: pickDate,
              icon: const Icon(Icons.calendar_month),
              label: Text(
                DateFormat('dd MMMM yyyy', 'id_ID').format(selectedDate),
              ),
            ),
          ),
          Expanded(
            child: FutureBuilder<String?>(
              future: _resolveOwnKaryawanId(),
              builder: (context, userSnapshot) {
                final ownKaryawanId = userSnapshot.data;
                final baseQuery = FirebaseFirestore.instance
                    .collection('absensi')
                    .where('tanggalKey', isEqualTo: dateKey);
                final stream = (ownKaryawanId == null || ownKaryawanId.isEmpty)
                    ? baseQuery.snapshots()
                    : baseQuery
                          .where('karyawanId', isEqualTo: ownKaryawanId)
                          .snapshots();

                return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: stream,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(child: Text('Error: ${snapshot.error}'));
                    }
                    if (!snapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final docs = [...snapshot.data!.docs];
                    docs.sort(
                      (a, b) => (a.data()['nama'] ?? '').toString().compareTo(
                        (b.data()['nama'] ?? '').toString(),
                      ),
                    );

                    if (docs.isEmpty) {
                      return const Center(child: Text('Belum ada absensi.'));
                    }

                    return ListView.builder(
                      itemCount: docs.length,
                      itemBuilder: (context, i) {
                        final d = docs[i].data();
                        return Card(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: ListTile(
                            onTap: () => showEvidence(d),
                            leading: const CircleAvatar(
                              child: Icon(Icons.person),
                            ),
                            title: Text(d['nama'] ?? '-'),
                            subtitle: Text(
                              '${d['jabatan'] ?? d['devisi'] ?? d['divisi'] ?? '-'}\nMasuk: ${formatTime(d['jamMasuk'])}  •  Pulang: ${formatTime(d['jamPulang'])}',
                            ),
                            trailing: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 120),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Flexible(
                                    child: Chip(
                                      label: Text(d['status'] ?? '-'),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Bukti',
                                    style: TextStyle(fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
