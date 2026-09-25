import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;

class ActivationEmail {
  // ============================================================
  // EMAILJS CONFIGURATION
  // Ganti dengan data dari akun EmailJS Anda.
  // ============================================================

  // Default config (can be overridden by Firestore `settings/emailjs` document)
  static const String _defaultServiceId =
      'service_pohe0tu'; //'service_pohe0tu';
  static const String _defaultTemplateId =
      'template_mj77s2g'; //'template_mj77s2g';
  static const String _defaultUserId =
      'f56hNpzcmtjb37XFL'; //'f56hNpzcmtjb37XFL';
  static const String _defaultAccessToken = '';

  static Future<Map<String, String>> loadConfig() async {
    final settingsRef = FirebaseFirestore.instance.doc('settings/emailjs');
    final settingsSnap = await settingsRef.get();
    final settings = settingsSnap.data() ?? <String, dynamic>{};

    return {
      'service_id': settings['service_id'] as String? ?? _defaultServiceId,
      'template_id': settings['template_id'] as String? ?? _defaultTemplateId,
      'user_id': settings['user_id'] as String? ?? _defaultUserId,
      'accessToken': settings['accessToken'] as String? ?? _defaultAccessToken,
    };
  }

  static Future<void> testConnection({required String toEmail}) async {
    final email = toEmail.trim().toLowerCase();
    if (email.isEmpty) {
      throw StateError('Email uji belum diisi.');
    }

    final config = await loadConfig();
    final serviceId = config['service_id']!;
    final templateId = config['template_id']!;
    final userId = config['user_id']!;
    final accessToken = config['accessToken'] ?? '';

    final uri = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');
    final body = {
      'service_id': serviceId,
      'template_id': templateId,
      'user_id': userId,
      if (accessToken.isNotEmpty) 'accessToken': accessToken,
      'template_params': {
        'email': email,
        'to_name': 'Admin',
        'name': 'EmailJS Test',
        'project_name': 'Absensi Relawan',
        'activation_url': 'https://example.com/emailjs-test',
        'activation_code': 'EMAILJS_TEST',
      },
    };

    final resp = await http.post(
      uri,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );

    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw StateError(
        'EmailJS test gagal (${resp.statusCode}): ${resp.body}',
      );
    }
  }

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

    final email = (data['email'] as String? ?? '').trim().toLowerCase();

    if (email.isEmpty) {
      throw StateError(
        'Email karyawan belum diisi.',
      );
    }

    // ------------------------------------------------------------
    // NAMA
    // ------------------------------------------------------------

    final name = (data['nama'] as String? ?? 'Karyawan').trim();

    // ------------------------------------------------------------
    // LINK AKTIVASI
    // ------------------------------------------------------------

    final projectId = Firebase.app().options.projectId;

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
    // KIRIM EMAIL MELALUI EmailJS REST API (lebih jelas pada error)
    // Config bisa diambil dari dokumen `settings/emailjs` di Firestore.
    // ------------------------------------------------------------

    // Baca konfigurasi EmailJS dari Firestore (jika ada), fallback ke default.
    final config = await loadConfig();

    final serviceId = config['service_id']!;
    final templateId = config['template_id']!;
    final userId = config['user_id']!;
    final accessToken = config['accessToken'] ?? '';

    try {
      final uri = Uri.parse('https://api.emailjs.com/api/v1.0/email/send');
      final body = {
        'service_id': serviceId,
        'template_id': templateId,
        'user_id': userId,
        if (accessToken.isNotEmpty) 'accessToken': accessToken,
        'template_params': {
          // Nama variabel ini HARUS sama dengan variable di EmailJS Template.
          'email': email,
          'to_name': name,
          'name': 'Absensi Relawan',
          'project_name': 'Absensi Relawan',
          'activation_url': activationUrl,
          'activation_code': employee.id,
        },
      };

      final resp = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(body),
      );

      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw StateError(
          'EmailJS gagal mengirim email (${resp.statusCode}): ${resp.body}',
        );
      }

      return;
    } catch (error) {
      throw StateError('Email gagal dikirim: $error');
    }
  }
}
