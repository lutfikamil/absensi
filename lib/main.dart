import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'activation_email.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID');
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const AbsensiApp());
}

class AbsensiApp extends StatelessWidget {
  const AbsensiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Absensi Relawan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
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
            if (!profile.hasData) {
              return const Scaffold(
                  body: Center(child: CircularProgressIndicator()));
            }
            final data = profile.data!.data();
            if (data?['role'] == 'karyawan' && data?['karyawanId'] is String) {
              return EmployeeHomePage(
                  karyawanId: data!['karyawanId'] as String);
            }
            return const OwnerHomePage();
          },
        );
      },
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool loading = false;
  bool obscure = true;

  Future<void> login() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      _msg('Email dan password wajib diisi.');
      return;
    }

    setState(() => loading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );
    } on FirebaseAuthException catch (e) {
      _msg(authMessage(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String authMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Email atau password salah.';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi nanti.';
      default:
        return e.message ?? 'Login gagal.';
    }
  }

  void _msg(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.storefront, size: 60),
                    const SizedBox(height: 12),
                    Text('Absensi Relawan',
                        style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 6),
                    const Text('Manajemen usaha'),
                    const SizedBox(height: 24),
                    TextField(
                      controller: email,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: password,
                      obscureText: obscure,
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => obscure = !obscure),
                          icon: Icon(obscure
                              ? Icons.visibility
                              : Icons.visibility_off),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: loading ? null : login,
                        child: loading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('LOGIN'),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RegisterOwnerPage(),
                          ),
                        );
                      },
                      child: const Text('Buat akun pemilik usaha'),
                    ),
                    TextButton(
                      onPressed: () {
                        final activationLink = Uri.base.queryParameters;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => RegisterEmployeePage(
                              initialAccessCode:
                                  activationLink['activationCode'],
                              initialEmail: activationLink['email'],
                            ),
                          ),
                        );
                      },
                      child: const Text('Aktivasi akun relawan/karyawan'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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
          const SnackBar(content: Text('Link aktivasi masuk ke antrean email.')),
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
  bool saving = false;

  @override
  void initState() {
    super.initState();
    final d = widget.doc?.data() ?? {};
    nama = TextEditingController(text: d['nama'] ?? '');
    email = TextEditingController(text: d['email'] ?? '');
    noHp = TextEditingController(text: d['noHp'] ?? '');
    jabatan = TextEditingController(text: d['jabatan'] ?? '');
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
            TextField(
              controller: jabatan,
              decoration: const InputDecoration(labelText: 'Jabatan'),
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

class AbsensiPage extends StatelessWidget {
  const AbsensiPage({super.key});

  Future<void> openAbsensiForm(
    BuildContext context,
    DocumentSnapshot<Map<String, dynamic>> employee,
    AttendanceType type,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => AttendanceProofSheet(employee: employee, type: type),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('karyawan')
          .where('status', isEqualTo: 'aktif')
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
          return const Center(
              child: Text('Tambahkan karyawan terlebih dahulu.'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: docs.length,
          itemBuilder: (context, i) {
            final employee = docs[i];
            final data = employee.data();
            return Card(
              child: ListTile(
                title: Text(data['nama'] ?? '-'),
                subtitle: Text(
                    '${data['jabatan'] ?? '-'}\nFoto dan lokasi GPS wajib dilampirkan.'),
                isThreeLine: true,
                trailing: Wrap(
                  spacing: 4,
                  children: [
                    IconButton(
                      tooltip: 'Absen masuk',
                      onPressed: () => openAbsensiForm(
                        context,
                        employee,
                        AttendanceType.masuk,
                      ),
                      icon: const Icon(Icons.login),
                    ),
                    IconButton(
                      tooltip: 'Absen pulang',
                      onPressed: () => openAbsensiForm(
                        context,
                        employee,
                        AttendanceType.pulang,
                      ),
                      icon: const Icon(Icons.logout),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

enum AttendanceType { masuk, pulang }

class AttendanceProofSheet extends StatefulWidget {
  final DocumentSnapshot<Map<String, dynamic>> employee;
  final AttendanceType type;

  const AttendanceProofSheet({
    super.key,
    required this.employee,
    required this.type,
  });

  @override
  State<AttendanceProofSheet> createState() => _AttendanceProofSheetState();
}

class _AttendanceProofSheetState extends State<AttendanceProofSheet> {
  static const _locationTimeout = Duration(seconds: 20);
  static const _networkTimeout = Duration(seconds: 25);
  final ImagePicker _picker = ImagePicker();
  XFile? _photo;
  Uint8List? _photoBytes;
  Position? _position;
  bool _takingPhoto = false;
  bool _gettingLocation = false;
  bool _saving = false;
  String? _savingStep;

  bool get _isMasuk => widget.type == AttendanceType.masuk;
  String get _label => _isMasuk ? 'masuk' : 'pulang';
  String get _todayKey => DateFormat('yyyy-MM-dd').format(DateTime.now());

  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _takePhoto() async {
    setState(() => _takingPhoto = true);
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        // Batasi ukuran sedari kamera agar kompresi tidak memblokir UI terlalu
        // lama pada perangkat relawan dengan foto beresolusi tinggi.
        maxWidth: 1280,
        maxHeight: 1280,
        imageQuality: 75,
        preferredCameraDevice: CameraDevice.front,
      );
      if (photo != null) {
        final bytes = await photo.readAsBytes();
        if (mounted) {
          setState(() {
            _photo = photo;
            _photoBytes = bytes;
          });
        }
      }
    } catch (_) {
      if (mounted) _message('Kamera tidak dapat dibuka. Periksa izin kamera.');
    } finally {
      if (mounted) setState(() => _takingPhoto = false);
    }
  }

  Future<void> _getLocation() async {
    setState(() => _gettingLocation = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _message('GPS belum aktif. Aktifkan GPS lalu coba lagi.');
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _message('Izin lokasi ditolak. Izinkan lokasi lalu coba lagi.');
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      ).timeout(_locationTimeout);
      if (mounted) setState(() => _position = position);
    } on TimeoutException {
      if (mounted) {
        _message('GPS belum mendapatkan lokasi. Coba di area terbuka lalu ulangi.');
      }
    } catch (_) {
      if (mounted) {
        _message('Lokasi GPS tidak tersedia. Aktifkan GPS dan izinkan lokasi.');
      }
    } finally {
      if (mounted) setState(() => _gettingLocation = false);
    }
  }

  Future<Uint8List> _compressPhoto() async {
    const maxSize = 200 * 1024;
    final originalBytes = _photoBytes ?? await _photo!.readAsBytes();
    final decoded = img.decodeImage(originalBytes);
    if (decoded == null) {
      throw StateError('Format foto tidak didukung.');
    }

    var photo = decoded;

    // Turunkan kualitas JPEG terlebih dahulu, lalu perkecil dimensi bila perlu.
    for (var resizeAttempt = 0; resizeAttempt < 6; resizeAttempt++) {
      for (var quality = 85; quality >= 20; quality -= 10) {
        final bytes =
            Uint8List.fromList(img.encodeJpg(photo, quality: quality));
        if (bytes.lengthInBytes <= maxSize) return bytes;
      }
      photo = img.copyResize(photo, width: (photo.width * 0.7).round());
    }

    throw StateError('Foto tidak dapat dikompresi hingga 200 KB.');
  }

  Future<String> _uploadPhoto(String attendanceId) async {
    final bytes = await _compressPhoto();
    final ref = FirebaseStorage.instance
        .ref()
        .child('absensi/$attendanceId/$_label.jpg');
    await ref
        .putData(bytes, SettableMetadata(contentType: 'image/jpeg'))
        .timeout(_networkTimeout);
    return ref.getDownloadURL().timeout(_networkTimeout);
  }

  void _setSavingStep(String step) {
    if (mounted) setState(() => _savingStep = step);
  }

  Future<void> _submit() async {
    if (_photo == null || _position == null) {
      _message('Foto dan lokasi GPS wajib diambil sebelum absen.');
      return;
    }

    setState(() {
      _saving = true;
      _savingStep = 'Memeriksa absensi hari ini...';
    });
    try {
      final now = DateTime.now();
      final id = '${widget.employee.id}_$_todayKey';
      final ref = FirebaseFirestore.instance.collection('absensi').doc(id);
      final existing = await ref.get().timeout(_networkTimeout);

      if (_isMasuk && existing.exists) {
        _message('Karyawan sudah absen masuk hari ini.');
        return;
      }
      if (!_isMasuk && !existing.exists) {
        _message('Belum ada absen masuk hari ini.');
        return;
      }
      if (!_isMasuk && existing.data()?['jamPulang'] != null) {
        _message('Karyawan sudah absen pulang.');
        return;
      }

      _setSavingStep('Mengompresi foto...');
      final photoUrl = await _uploadPhoto(id);
      _setSavingStep('Menyimpan lokasi dan absensi...');
      final location = <String, dynamic>{
        'latitude': _position!.latitude,
        'longitude': _position!.longitude,
        'accuracy': _position!.accuracy,
        'recordedAt': Timestamp.fromDate(now),
      };

      final employeeName = widget.employee.data()?['nama'] ?? 'Karyawan';

      if (_isMasuk) {
        await ref.set({
          'karyawanId': widget.employee.id,
          'nama': employeeName,
          'tanggalKey': _todayKey,
          'tanggal': Timestamp.fromDate(DateTime(now.year, now.month, now.day)),
          'jamMasuk': Timestamp.fromDate(now),
          'jamPulang': null,
          'fotoMasukUrl': photoUrl,
          'lokasiMasuk': location,
          'status': 'hadir',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        }).timeout(_networkTimeout);
      } else {
        await ref.update({
          'jamPulang': Timestamp.fromDate(now),
          'fotoPulangUrl': photoUrl,
          'lokasiPulang': location,
          'updatedAt': FieldValue.serverTimestamp(),
        }).timeout(_networkTimeout);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$employeeName berhasil absen $_label.')),
        );
      }
    } on TimeoutException {
      if (mounted) {
        _message('Proses terlalu lama. Periksa koneksi internet lalu coba lagi.');
      }
    } on FirebaseException catch (_) {
      if (mounted) {
        _message(
            'Gagal menyimpan absensi. Periksa koneksi dan Firebase Storage.');
      }
    } catch (_) {
      if (mounted) _message('Gagal mengirim bukti absensi. Coba lagi.');
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _savingStep = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Absen ${_label[0].toUpperCase()}${_label.substring(1)}',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(widget.employee.data()?['nama'] ?? '-'),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _takingPhoto || _saving ? null : _takePhoto,
              icon: _takingPhoto
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(_photo == null
                      ? Icons.camera_alt_outlined
                      : Icons.check_circle),
              label: Text(_photo == null ? 'Ambil foto' : 'Foto siap diunggah'),
            ),
            if (_photoBytes != null) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Image.memory(
                      _photoBytes!,
                      height: 180,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: FilledButton.icon(
                        onPressed: _takingPhoto || _saving ? null : _takePhoto,
                        icon: const Icon(Icons.camera_alt_outlined),
                        label: const Text('Ganti foto'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _gettingLocation || _saving ? null : _getLocation,
              icon: _gettingLocation
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : Icon(_position == null
                      ? Icons.my_location_outlined
                      : Icons.check_circle),
              label: Text(_position == null
                  ? 'Ambil lokasi GPS'
                  : '${_position!.latitude.toStringAsFixed(6)}, ${_position!.longitude.toStringAsFixed(6)}'),
            ),
            if (_position != null) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  height: 180,
                  child: GoogleMap(
                    key: ValueKey(
                      '${_position!.latitude},${_position!.longitude}',
                    ),
                    initialCameraPosition: CameraPosition(
                      target: LatLng(
                        _position!.latitude,
                        _position!.longitude,
                      ),
                      zoom: 16,
                    ),
                    markers: {
                      Marker(
                        markerId: const MarkerId('attendance-location'),
                        position: LatLng(
                          _position!.latitude,
                          _position!.longitude,
                        ),
                        infoWindow: const InfoWindow(title: 'Titik absensi'),
                      ),
                    },
                    compassEnabled: false,
                    mapToolbarEnabled: false,
                    myLocationButtonEnabled: false,
                    zoomControlsEnabled: false,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            const Text(
              'Foto diperkecil otomatis hingga maksimal 200 KB. Lokasi GPS dikirim sebagai bukti absensi.',
            ),
            if (_savingStep != null) ...[
              const SizedBox(height: 8),
              Text(_savingStep!, textAlign: TextAlign.center),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _saving ? null : _submit,
              icon: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.send),
              label: Text(_saving ? 'Mengirim...' : 'Kirim absensi'),
            ),
          ],
        ),
      ),
    );
  }
}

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
                    child:
                        Image.network(photoUrl, height: 160, fit: BoxFit.cover),
                  ),
                ],
                const SizedBox(height: 8),
                Text(latitude == null || longitude == null
                    ? 'Bukti belum tersedia'
                    : 'GPS: $latitude, $longitude'),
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
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: OutlinedButton.icon(
            onPressed: pickDate,
            icon: const Icon(Icons.calendar_month),
            label:
                Text(DateFormat('dd MMMM yyyy', 'id_ID').format(selectedDate)),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('absensi')
                .where('tanggalKey', isEqualTo: dateKey)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final docs = [...snapshot.data!.docs];
              docs.sort((a, b) => (a.data()['nama'] ?? '')
                  .toString()
                  .compareTo((b.data()['nama'] ?? '').toString()));

              if (docs.isEmpty) {
                return const Center(child: Text('Belum ada absensi.'));
              }

              return ListView.builder(
                itemCount: docs.length,
                itemBuilder: (context, i) {
                  final d = docs[i].data();
                  return Card(
                    margin:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    child: ListTile(
                      onTap: () => showEvidence(d),
                      leading: const CircleAvatar(
                        child: Icon(Icons.person),
                      ),
                      title: Text(d['nama'] ?? '-'),
                      subtitle: Text(
                        'Masuk: ${formatTime(d['jamMasuk'])}  •  Pulang: ${formatTime(d['jamPulang'])}',
                      ),
                      trailing: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Chip(label: Text(d['status'] ?? '-')),
                          const Text('Bukti', style: TextStyle(fontSize: 11)),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
