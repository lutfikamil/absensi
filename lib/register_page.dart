import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'riwayat_page.dart';
import 'dashboard_page.dart';
import 'karyawan_page.dart';
import 'absensi_page.dart';

class RegisterOwnerPage extends StatefulWidget {
  const RegisterOwnerPage({super.key});

  @override
  State<RegisterOwnerPage> createState() => _RegisterOwnerPageState();
}

class _RegisterOwnerPageState extends State<RegisterOwnerPage> {
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  bool loading = false;

  Future<void> register() async {
    if (name.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        password.text.length < 6) {
      _msg('Nama, email, dan password minimal 6 karakter wajib diisi.');
      return;
    }

    setState(() => loading = true);
    try {
      final credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(credential.user!.uid)
          .set({
        'nama': name.text.trim(),
        'email': email.text.trim(),
        'role': 'owner',
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      _msg(e.message ?? 'Registrasi gagal.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _msg(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Pemilik')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Nama pemilik'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: password,
                  obscureText: true,
                  decoration:
                      const InputDecoration(labelText: 'Password minimal 6'),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: loading ? null : register,
                    child: loading
                        ? const CircularProgressIndicator()
                        : const Text('DAFTAR'),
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

class RegisterEmployeePage extends StatefulWidget {
  final String? initialAccessCode;
  final String? initialEmail;

  const RegisterEmployeePage({
    super.key,
    this.initialAccessCode,
    this.initialEmail,
  });

  @override
  State<RegisterEmployeePage> createState() => _RegisterEmployeePageState();
}

class _RegisterEmployeePageState extends State<RegisterEmployeePage> {
  late final TextEditingController accessCode;
  late final TextEditingController email;
  final password = TextEditingController();
  bool loading = false;
  User? createdUser;

  @override
  void initState() {
    super.initState();
    accessCode = TextEditingController(text: widget.initialAccessCode ?? '');
    email = TextEditingController(text: widget.initialEmail ?? '');
  }

  Future<void> register() async {
    if (accessCode.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        password.text.length < 6) {
      _message(
          'Kode akses, email, dan password minimal 6 karakter wajib diisi.');
      return;
    }
    setState(() => loading = true);
    try {
      final credential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.text.trim().toLowerCase(),
        password: password.text,
      );
      createdUser = credential.user;
      await FirebaseFirestore.instance
          .collection('users')
          .doc(credential.user!.uid)
          .set({
        'email': email.text.trim().toLowerCase(),
        'role': 'karyawan',
        'karyawanId': accessCode.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) Navigator.pop(context);
    } on FirebaseException catch (e) {
      await createdUser?.delete();
      await FirebaseAuth.instance.signOut();
      _message(e.message ??
          'Aktivasi akun gagal. Pastikan kode akses dan email sesuai data dari owner.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  @override
  void dispose() {
    accessCode.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Aktivasi akun relawan')),
        body: Center(
            child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(children: [
              const Text(
                  'Gunakan tautan aktivasi dari owner atau masukkan kode akses dan email yang terdaftar.'),
              const SizedBox(height: 16),
              TextField(
                  controller: accessCode,
                  decoration:
                      const InputDecoration(labelText: 'Kode akses relawan')),
              const SizedBox(height: 12),
              TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration:
                      const InputDecoration(labelText: 'Email terdaftar')),
              const SizedBox(height: 12),
              TextField(
                  controller: password,
                  obscureText: true,
                  decoration:
                      const InputDecoration(labelText: 'Password minimal 6')),
              const SizedBox(height: 24),
              SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: loading ? null : register,
                    child: loading
                        ? const CircularProgressIndicator()
                        : const Text('AKTIVASI AKUN'),
                  )),
            ]),
          ),
        )),
      );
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

class OwnerHomePage extends StatefulWidget {
  const OwnerHomePage({super.key});

  @override
  State<OwnerHomePage> createState() => _OwnerHomePageState();
}

class _OwnerHomePageState extends State<OwnerHomePage> {
  int index = 0;

  final pages = const [
    DashboardPage(),
    KaryawanPage(),
    AbsensiPage(),
    RiwayatPage(),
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
        ],
      ),
    );
  }
}
