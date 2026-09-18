import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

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
        if (snapshot.data == null) return const LoginPage();
        return const OwnerHomePage();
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
                      '${data['jabatan'] ?? '-'} • ${aktif ? 'Aktif' : 'Nonaktif'}'),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') openForm(context, d);
                      if (value == 'status') deactivate(context, d);
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(value: 'edit', child: Text('Edit')),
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
    if (nama.text.trim().isEmpty) return;
    setState(() => saving = true);
    try {
      final ref = widget.doc?.reference ??
          FirebaseFirestore.instance.collection('karyawan').doc();

      await ref.set({
        'nama': nama.text.trim(),
        'email': email.text.trim(),
        'noHp': noHp.text.trim(),
        'jabatan': jabatan.text.trim(),
        'gaji': double.tryParse(gaji.text.replaceAll(',', '.')) ?? 0,
        'status': widget.doc?.data()?['status'] ?? 'aktif',
        'createdAt':
            widget.doc?.data()?['createdAt'] ?? FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => saving = false);
    }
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
              decoration: const InputDecoration(labelText: 'Email'),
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

  String todayKey() => DateFormat('yyyy-MM-dd').format(DateTime.now());

  Future<void> absenMasuk(BuildContext context,
      QueryDocumentSnapshot<Map<String, dynamic>> employee) async {
    final now = DateTime.now();
    final key = todayKey();
    final id = '${employee.id}_$key';
    final ref = FirebaseFirestore.instance.collection('absensi').doc(id);

    final existing = await ref.get();
    if (existing.exists) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Karyawan sudah absen masuk hari ini.')),
        );
      }
      return;
    }

    await ref.set({
      'karyawanId': employee.id,
      'nama': employee.data()['nama'],
      'tanggalKey': key,
      'tanggal': Timestamp.fromDate(DateTime(now.year, now.month, now.day)),
      'jamMasuk': Timestamp.fromDate(now),
      'jamPulang': null,
      'status': 'hadir',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${employee.data()['nama']} berhasil absen.')),
      );
    }
  }

  Future<void> absenPulang(BuildContext context,
      QueryDocumentSnapshot<Map<String, dynamic>> employee) async {
    final key = todayKey();
    final id = '${employee.id}_$key';
    final ref = FirebaseFirestore.instance.collection('absensi').doc(id);
    final existing = await ref.get();

    if (!existing.exists) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Belum ada absen masuk hari ini.')),
        );
      }
      return;
    }

    if (existing.data()?['jamPulang'] != null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Karyawan sudah absen pulang.')),
        );
      }
      return;
    }

    await ref.update({
      'jamPulang': Timestamp.now(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${employee.data()['nama']} berhasil pulang.')),
      );
    }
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
                subtitle: Text(data['jabatan'] ?? '-'),
                trailing: Wrap(
                  spacing: 4,
                  children: [
                    IconButton(
                      tooltip: 'Masuk',
                      onPressed: () => absenMasuk(context, employee),
                      icon: const Icon(Icons.login),
                    ),
                    IconButton(
                      tooltip: 'Pulang',
                      onPressed: () => absenPulang(context, employee),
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
                      leading: const CircleAvatar(
                        child: Icon(Icons.person),
                      ),
                      title: Text(d['nama'] ?? '-'),
                      subtitle: Text(
                        'Masuk: ${formatTime(d['jamMasuk'])}  •  Pulang: ${formatTime(d['jamPulang'])}',
                      ),
                      trailing: Chip(
                        label: Text(d['status'] ?? '-'),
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
