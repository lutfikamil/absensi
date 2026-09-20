import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'main.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  Stream<QuerySnapshot<Map<String, dynamic>>> get employees =>
      FirebaseFirestore.instance.collection('karyawan').snapshots();

  Stream<QuerySnapshot<Map<String, dynamic>>> get todayAttendance =>
      FirebaseFirestore.instance
          .collection('absensi')
          .where('tanggalKey',
              isEqualTo: DateFormat('yyyy-MM-dd').format(DateTime.now()))
          .snapshots();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: employees,
      builder: (context, emp) {
        final total = emp.data?.docs.length ?? 0;
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: todayAttendance,
          builder: (context, att) {
            final hadir = att.data?.docs.length ?? 0;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Ringkasan hari ini',
                    style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        title: 'Karyawan',
                        value: '$total',
                        icon: Icons.people,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        title: 'Sudah absen',
                        value: '$hadir',
                        icon: Icons.check_circle_outline,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.calendar_today),
                    title: const Text('Tanggal'),
                    subtitle: Text(DateFormat('EEEE, dd MMMM yyyy', 'id_ID')
                        .format(DateTime.now())),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
