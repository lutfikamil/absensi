import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'activation_email.dart';

class PengaturanPage extends StatelessWidget {
  const PengaturanPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SettingsTile(
            icon: Icons.email_outlined,
            title: 'EmailJS',
            subtitle: 'Konfigurasi service, template, dan user ID',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const EmailJsSettingsPage()),
              );
            },
          ),
          const SizedBox(height: 12),
          _SettingsTile(
            icon: Icons.cloud_upload_outlined,
            title: 'Cloudinary',
            subtitle: 'Konfigurasi cloud name dan upload preset',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const CloudinarySettingsPage(),
                ),
              );
            },
          ),
/*          const SizedBox(height: 12),
          _SettingsTile(
            icon: Icons.menu_book_outlined,
            title: 'Panduan Setup',
            subtitle: 'Cara daftar dan mengisi EmailJS serta Cloudinary',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SetupGuidePage()),
              );
            },
          ),
*/
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor:
              Theme.of(context).primaryColor.withValues(alpha: 0.12),
          child: Icon(icon, color: Theme.of(context).primaryColor),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class SetupGuidePage extends StatelessWidget {
  const SetupGuidePage({super.key});

  static const String _emailTemplateExample = '''<!doctype html>
<html>
  <head>
    <meta charset="utf-8" />
    <meta name="viewport" content="width=device-width,initial-scale=1" />
    <style>
      body {
        font-family: Arial, Helvetica, sans-serif;
        color: #333;
        margin: 0;
        padding: 20px;
      }
      .container {
        max-width: 600px;
        margin: 0 auto;
      }
      .btn {
        display: inline-block;
        padding: 12px 18px;
        background: #1a73e8;
        color: #fff;
        text-decoration: none;
        border-radius: 6px;
      }
      .footer {
        font-size: 12px;
        color: #666;
        margin-top: 20px;
      }
    </style>
  </head>
  <body>
    <div class="container">
      <h2>Halo {{to_name}},</h2>
      <p>Terima kasih, Anda telah didaftarkan di <strong>{{project_name}}</strong>.</p>
      <p>Klik tombol di bawah untuk mengaktifkan akun Anda:</p>
      <p><a class="btn" href="{{activation_url}}">Aktifkan Akun</a></p>
      <p>Jika tombol tidak bekerja, buka link berikut di browser:</p>
      <p><a href="{{activation_url}}">{{activation_url}}</a></p>
      <p>Atau gunakan kode aktivasi ini:</p>
      <p style="font-weight:700;font-size:1.1em">{{activation_code}}</p>
      <hr />
      <p class="footer">
        Jika Anda tidak meminta aktivasi ini, abaikan email ini.<br />
        Salam,<br />
        {{project_name}}
      </p>
    </div>
  </body>
</html>''';

  Future<void> _copyTemplate(BuildContext context) async {
    await Clipboard.setData(
      const ClipboardData(text: _emailTemplateExample),
    );

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Template EmailJS berhasil disalin.'),
      ),
    );
  }

  Widget _section(BuildContext context, String title, List<String> items) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ...items.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• ',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    Expanded(child: Text(item)),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Panduan Setup')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Panduan pengisian EmailJS dan Cloudinary',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            _section(
              context,
              '1. EmailJS untuk kirim email aktivasi',
              [
                'Buka https://www.emailjs.com, lalu daftar akun dan masuk ke dashboard.',
                'Pilih Email Services, lalu hubungkan akun Gmail/SMTP yang ingin dipakai untuk mengirim email.',
                'Setelah layanan aktif, catat Service ID dari layanan yang sudah dibuat.',
                'Masuk ke Email Templates dan buat template baru untuk email aktivasi.',
                'Gunakan variabel berikut: {{email}}, {{to_name}}, {{name}}, {{project_name}}, {{activation_url}}, {{activation_code}}.',
                'Simpan template dan catat Template ID.',
                'Buka menu Account atau API Keys untuk melihat Public Key dan Access Token.',
                'Di aplikasi, isi field: Service ID, Template ID, Public Key (user_id), Access Token (private key).',
                'Gunakan tombol Test EmailJS untuk memastikan email terkirim ke alamat uji.',
              ],
            ),
            _section(
              context,
              '2. Cloudinary untuk upload foto absensi',
              [
                'Buka https://cloudinary.com dan daftar akun.',
                'Setelah masuk ke dashboard, catat Cloud Name yang muncul di akun Anda.',
                'Masuk ke Settings > Upload > Upload Presets.',
                'Buat preset baru dan pilih mode Unsigned untuk memudahkan upload dari aplikasi.',
                'Simpan preset dan catat nama Upload Preset.',
                'Di aplikasi, isi field Cloud Name dan Upload Preset sesuai nilai dari Cloudinary.',
                'Fungsi Cloudinary di aplikasi adalah menyimpan foto bukti absensi dan mengembalikan URL foto.',
              ],
            ),
            _section(
              context,
              '3. Poin penting sebelum simpan',
              [
                'Pastikan tidak ada spasi berlebih di depan atau belakang nilai yang diinput.',
                'Template EmailJS harus memiliki variabel yang sama persis dengan yang dipakai di aplikasi.',
                'Jika pengiriman email gagal, periksa Service ID, Template ID, Public Key, dan Access Token.',
                'Jika foto gagal upload, periksa Cloud Name, Upload Preset, dan apakah preset dibuat dalam mode Unsigned.',
                'Setelah semua data benar, klik Simpan pada masing-masing menu.',
              ],
            ),
            _section(
              context,
              '4. Contoh pengisian yang benar',
              [
                'EmailJS: Service ID = service_xxxxx, Template ID = template_xxxxx, Public Key = xxxxxxxxxxxx, Access Token = xxxxxxxxxxxx.',
                'Cloudinary: Cloud Name = contohcloud, Upload Preset = absensi_upload.',
                'Email uji: admin@contoh.com',
              ],
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Template EmailJS siap salin',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      TextButton.icon(
                        onPressed: () => _copyTemplate(context),
                        icon: const Icon(Icons.copy_all_outlined),
                        label: const Text('Salin'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SelectableText(
                    _emailTemplateExample,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EmailJsSettingsPage extends StatefulWidget {
  const EmailJsSettingsPage({super.key});

  @override
  State<EmailJsSettingsPage> createState() => _EmailJsSettingsPageState();
}

class _EmailJsSettingsPageState extends State<EmailJsSettingsPage> {
  final _serviceController = TextEditingController();
  final _templateController = TextEditingController();
  final _userIdController = TextEditingController();
  final _accessTokenController = TextEditingController();
  final _testEmailController = TextEditingController();
  bool _saving = false;
  bool _testing = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final doc = await FirebaseFirestore.instance.doc('settings/emailjs').get();
    final data = doc.data() ?? {};
    _serviceController.text = data['service_id'] ?? '';
    _templateController.text = data['template_id'] ?? '';
    _userIdController.text = data['user_id'] ?? '';
    _accessTokenController.text = data['accessToken'] ?? '';
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.doc('settings/emailjs').set({
        'service_id': _serviceController.text.trim(),
        'template_id': _templateController.text.trim(),
        'user_id': _userIdController.text.trim(),
        'accessToken': _accessTokenController.text.trim(),
      }, SetOptions(merge: true));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pengaturan EmailJS disimpan.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _formatEmailError(Object error) {
    final message = error.toString();
    return message
        .replaceFirst('Exception: ', '')
        .replaceFirst('StateError: ', '')
        .replaceFirst('Error: ', '');
  }

  Future<void> _testEmailJs() async {
    final email = _testEmailController.text.trim();
    if (email.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Masukkan email uji terlebih dahulu.')),
        );
      }
      return;
    }

    setState(() => _testing = true);
    try {
      await ActivationEmail.testConnection(toEmail: email);
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('EmailJS Berhasil'),
            content: Text(
              'Koneksi EmailJS berhasil. Email uji telah dikirim ke $email.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Tutup'),
              ),
            ],
          ),
        );
      }
    } catch (error) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('EmailJS Gagal'),
            content: Text(_formatEmailError(error)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Tutup'),
              ),
            ],
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  void dispose() {
    _serviceController.dispose();
    _templateController.dispose();
    _userIdController.dispose();
    _accessTokenController.dispose();
    _testEmailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('EmailJS')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            TextField(
              controller: _serviceController,
              decoration: const InputDecoration(labelText: 'Service ID'),
            ),
            TextField(
              controller: _templateController,
              decoration: const InputDecoration(labelText: 'Template ID'),
            ),
            TextField(
              controller: _userIdController,
              decoration:
                  const InputDecoration(labelText: 'Public Key (user_id)'),
            ),
            TextField(
              controller: _accessTokenController,
              decoration: const InputDecoration(
                labelText: 'Access Token (private key)',
              ),
              obscureText: true,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _testEmailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email uji EmailJS',
                hintText: 'admin@contoh.com',
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Simpan'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _testing ? null : _testEmailJs,
                    child: _testing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Test EmailJS'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SetupGuidePage()),
                );
              },
              icon: const Icon(Icons.help_outline),
              label: const Text('Lihat panduan'),
            ),
          ],
        ),
      ),
    );
  }
}

class CloudinarySettingsPage extends StatefulWidget {
  const CloudinarySettingsPage({super.key});

  @override
  State<CloudinarySettingsPage> createState() => _CloudinarySettingsPageState();
}

class _CloudinarySettingsPageState extends State<CloudinarySettingsPage> {
  final _cloudNameController = TextEditingController();
  final _uploadPresetController = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final attendanceSettings =
        FirebaseFirestore.instance.doc('settings/attendance');
    final doc = await attendanceSettings.get();
    var data = doc.data() ?? <String, dynamic>{};

    // Move the non-sensitive Cloudinary configuration out of the legacy
    // EmailJS document the first time an owner opens this page. This keeps
    // existing installations working without exposing the EmailJS token to
    // employee accounts.
    if (!doc.exists) {
      final legacy =
          await FirebaseFirestore.instance.doc('settings/emailjs').get();
      final legacyData = legacy.data() ?? <String, dynamic>{};
      final cloudName = (legacyData['cloud_name'] as String? ?? '').trim();
      final uploadPreset =
          (legacyData['cloudinary_upload_preset'] as String? ?? '').trim();
      if (cloudName.isNotEmpty && uploadPreset.isNotEmpty) {
        data = {
          'cloud_name': cloudName,
          'cloudinary_upload_preset': uploadPreset,
        };
        await attendanceSettings.set(data);
      }
    }

    _cloudNameController.text = data['cloud_name'] ?? '';
    _uploadPresetController.text = data['cloudinary_upload_preset'] ?? '';
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    final cloudName = _cloudNameController.text.trim();
    final uploadPreset = _uploadPresetController.text.trim();

    if (cloudName.isEmpty || uploadPreset.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cloud Name dan Upload Preset wajib diisi.'),
          ),
        );
      }
      return;
    }

    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.doc('settings/attendance').set({
        'cloud_name': cloudName,
        'cloudinary_upload_preset': uploadPreset,
      }, SetOptions(merge: true));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Pengaturan Cloudinary disimpan.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _cloudNameController.dispose();
    _uploadPresetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cloudinary')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            TextField(
              controller: _cloudNameController,
              decoration: const InputDecoration(labelText: 'Cloud Name'),
            ),
            TextField(
              controller: _uploadPresetController,
              decoration: const InputDecoration(labelText: 'Upload Preset'),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Simpan'),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SetupGuidePage()),
                );
              },
              icon: const Icon(Icons.help_outline),
              label: const Text('Lihat panduan'),
            ),
          ],
        ),
      ),
    );
  }
}
