import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../absensi_page.dart';
import '../dashboard_page.dart';
import '../karyawan_page.dart';
import '../laporan/laporan_page.dart';
import '../pengaturan_page.dart';
import '../riwayat_page.dart';
import 'employee_home_page.dart';
import 'role_permissions.dart';

class HomePage extends StatefulWidget {
  final String role;
  final String? karyawanId;

  const HomePage({super.key, required this.role, this.karyawanId});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int index = 0;

  @override
  Widget build(BuildContext context) {
    final normalizedRole = widget.role.trim().toLowerCase();

    if (normalizedRole == 'karyawan') {
      if (widget.karyawanId == null || widget.karyawanId!.trim().isEmpty) {
        return const Scaffold(
          body: Center(
            child: Text('Akses karyawan tidak valid. Silakan login kembali.'),
          ),
        );
      }
      return EmployeeHomeContent(karyawanId: widget.karyawanId!);
    }

    final permissions = HomePagePermissions.forRole(widget.role);

    final pages = <Widget>[
      if (permissions.canSeeDashboard) const DashboardPage(),
      if (permissions.canSeeEmployees) const KaryawanPage(),
      if (permissions.canSeeAttendance) const AbsensiPage(),
      if (permissions.canSeeHistory) const RiwayatPage(),
      if (permissions.canSeeReports) const LaporanPage(),
      if (permissions.canSeeSettings) const PengaturanPage(),
    ];

    final destinations = <NavigationDestination>[
      if (permissions.canSeeDashboard)
        const NavigationDestination(
          icon: Icon(Icons.dashboard_outlined),
          label: 'Dashboard',
        ),
      if (permissions.canSeeEmployees)
        const NavigationDestination(
          icon: Icon(Icons.people_outline),
          label: 'Karyawan',
        ),
      if (permissions.canSeeAttendance)
        const NavigationDestination(
          icon: Icon(Icons.fingerprint),
          label: 'Absensi',
        ),
      if (permissions.canSeeHistory)
        const NavigationDestination(
          icon: Icon(Icons.history),
          label: 'Riwayat',
        ),
      if (permissions.canSeeReports)
        const NavigationDestination(
          icon: Icon(Icons.assessment_outlined),
          label: 'Laporan',
        ),
      if (permissions.canSeeSettings)
        const NavigationDestination(
          icon: Icon(Icons.settings),
          label: 'Pengaturan',
        ),
    ];

    if (pages.isEmpty || destinations.isEmpty) {
      return const Scaffold(
        body: Center(
          child: Text('Akses tidak tersedia. Silakan login kembali.'),
        ),
      );
    }

    final title = normalizedRole == 'staff'
        ? 'Staff - Absensi'
        : 'Absensi Karyawan';

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            onPressed: FirebaseAuth.instance.signOut,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: pages[index >= pages.length ? 0 : index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: index >= destinations.length ? 0 : index,
        onDestinationSelected: (value) => setState(() => index = value),
        destinations: destinations,
      ),
    );
  }
}

class OwnerHomePage extends StatelessWidget {
  const OwnerHomePage({super.key});

  @override
  Widget build(BuildContext context) => const HomePage(role: 'owner');
}

class StaffHomePage extends StatelessWidget {
  const StaffHomePage({super.key});

  @override
  Widget build(BuildContext context) => const HomePage(role: 'staff');
}
