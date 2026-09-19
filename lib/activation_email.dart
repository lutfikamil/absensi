import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

/// Adds an activation email to the queue processed by Firebase's
/// Trigger Email extension.
class ActivationEmail {
  static Future<void> send(
    DocumentReference<Map<String, dynamic>> employee,
  ) async {
    final data = (await employee.get()).data();
    if (data == null) {
      throw StateError('Data karyawan tidak ditemukan.');
    }

    final email = (data['email'] as String? ?? '').trim().toLowerCase();
    if (email.isEmpty) {
      throw StateError('Email karyawan belum diisi.');
    }

    final projectId = Firebase.app().options.projectId;
    final activationUrl = Uri.https('$projectId.web.app', '/', {
      'activationCode': employee.id,
      'email': email,
    });
    final name = (data['nama'] as String? ?? 'Relawan').trim();

    await FirebaseFirestore.instance.collection('mail').add({
      'to': [email],
      'message': {
        'subject': 'Aktivasi akun Absensi Relawan',
        'text': '''Halo $name,

Silakan aktivasi akun Absensi Relawan melalui tautan berikut:
$activationUrl

Tautan ini memakai email Anda dan kode akses yang sudah terisi. Buat password minimal 6 karakter untuk menyelesaikan aktivasi.
''',
        'html': '''<p>Halo $name,</p>
<p>Silakan <a href="$activationUrl">aktivasi akun Absensi Relawan</a>.</p>
<p>Tautan ini memakai email Anda dan kode akses yang sudah terisi. Buat password minimal 6 karakter untuk menyelesaikan aktivasi.</p>''',
      },
      'employeeId': employee.id,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
