import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:emailjs/emailjs.dart' as emailjs;
import 'package:firebase_core/firebase_core.dart';

class ActivationEmail {
  // ============================================================
  // EMAILJS CONFIGURATION
  // Ganti dengan data dari akun EmailJS Anda.
  // ============================================================

  static const String serviceId = 'service_pohe0tu';
  static const String templateId = 'template_mj77s2g';
  static const String publicKey = 'f56hNpzcmtjb37XFL';

  // ============================================================

  static Future<void> send(
    DocumentReference<Map<String, dynamic>> employee,
  ) async {
    // Ambil data karyawan dari Firestore.
    final snapshot = await employee.get();
    final data = snapshot.data();

    if (data == null) {
      throw StateError(
        'Data karyawan tidak ditemukan.',
      );
    }

    // ------------------------------------------------------------
    // EMAIL
    // ------------------------------------------------------------

    final email =
        (data['email'] as String? ?? '')
            .trim()
            .toLowerCase();

    if (email.isEmpty) {
      throw StateError(
        'Email karyawan belum diisi.',
      );
    }

    // ------------------------------------------------------------
    // NAMA
    // ------------------------------------------------------------

    final name =
        (data['nama'] as String? ?? 'Karyawan')
            .trim();

    // ------------------------------------------------------------
    // LINK AKTIVASI
    // ------------------------------------------------------------

    final projectId =
        Firebase.app().options.projectId;

    if (projectId.isEmpty) {
      throw StateError(
        'Firebase project ID tidak ditemukan.',
      );
    }

    final activationUrl = Uri.https(
      '$projectId.web.app',
      '/',
      {
        'activationCode': employee.id,
        'email': email,
      },
    ).toString();

    // ------------------------------------------------------------
    // KIRIM EMAIL MELALUI EMAILJS
    // ------------------------------------------------------------

    try {
      final response = await emailjs.send(
        serviceId,
        templateId,
        {
          // Nama variabel ini HARUS sama dengan
          // variable yang digunakan di EmailJS Template.

          'to_email': email,
          'to_name': name,
          'activation_url': activationUrl,
          'activation_code': employee.id,
          'project_name': 'Absensi Relawan',
        },
        const emailjs.Options(
          publicKey: publicKey,
        ),
      );

      print(
        'EmailJS berhasil mengirim email: $response',
      );
    } catch (error) {
      print(
        'EmailJS gagal mengirim email: $error',
      );

      if (error is emailjs.EmailJSResponseStatus) {
        throw StateError(
          'Email gagal dikirim.\n'
          'Status: ${error.status}\n'
          'Pesan: ${error.text}',
        );
      }

      throw StateError(
        'Email gagal dikirim: $error',
      );
    }
  }
}