import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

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
            ]);
          },
        ),
      );
}
