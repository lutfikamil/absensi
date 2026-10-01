import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'firebase_options.dart';
import 'access_roles.dart';
import 'login_page.dart';
import 'register_page.dart';
import 'home/home_page.dart' hide AppRole;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const AbsensiApp());
}

class AbsensiApp extends StatelessWidget {
  const AbsensiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Absensi Karyawan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color.fromARGB(255, 3, 109, 248),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color.fromARGB(255, 3, 109, 248),
          foregroundColor: Colors.white,
          elevation: 2,
          centerTitle: false,
        ),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        final user = snapshot.data;
        if (user == null) {
          final activationLink = Uri.base.queryParameters;
          if (activationLink['activationCode'] != null &&
              activationLink['email'] != null) {
            return RegisterEmployeePage(
              initialAccessCode: activationLink['activationCode'],
              initialEmail: activationLink['email'],
            );
          }
          return const LoginPage();
        }
        return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get(),
          builder: (context, profile) {
            if (profile.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (profile.hasError) {
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.error_outline, size: 48),
                        const SizedBox(height: 12),
                        const Text('Gagal memuat data akun.'),
                        const SizedBox(height: 8),
                        const Text('Silakan login kembali atau hubungi owner.'),
                        const SizedBox(height: 16),
                        OutlinedButton.icon(
                          onPressed: FirebaseAuth.instance.signOut,
                          icon: const Icon(Icons.logout),
                          label: const Text('Keluar'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            final userDoc = profile.data;
            if (userDoc == null || !userDoc.exists) {
              return const AccessDeniedPage();
            }

            final data = userDoc.data();
            final role = appRoleFromValue(data?['role'] as String?);
            if (role == AppRole.employee && data?['karyawanId'] is String) {
              return HomePage(
                role: 'karyawan',
                karyawanId: data!['karyawanId'] as String,
              );
            }
            if (role == AppRole.owner || role == AppRole.staff) {
              return HomePage(role: role == AppRole.owner ? 'owner' : 'staff');
            }
            return const AccessDeniedPage();
          },
        );
      },
    );
  }
}

class AccessDeniedPage extends StatelessWidget {
  const AccessDeniedPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Akses dibatasi')),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 48),
            const SizedBox(height: 16),
            Text(
              'Akun Anda belum memiliki akses ke aplikasi.',
              style: Theme.of(context).textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Hubungi owner untuk memeriksa role dan status akun Anda.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: () => FirebaseAuth.instance.signOut(),
              icon: const Icon(Icons.logout),
              label: const Text('Keluar'),
            ),
          ],
        ),
      ),
    ),
  );
}

class StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon),
            const SizedBox(height: 10),
            Text(title),
            Text(value, style: Theme.of(context).textTheme.headlineMedium),
          ],
        ),
      ),
    );
  }
}
