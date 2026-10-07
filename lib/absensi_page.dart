import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import 'access_roles.dart';

class AbsensiPage extends StatefulWidget {
  const AbsensiPage({super.key});

  @override
  State<AbsensiPage> createState() => _AbsensiPageState();
}

enum SortOption { namaAsc, namaDesc, jabatanAsc, jabatanDesc }

class _AbsensiPageState extends State<AbsensiPage> {
  SortOption _sort = SortOption.namaAsc;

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
      // Get active employees and sort client-side based on selected option
      stream: FirebaseFirestore.instance
          .collection('karyawan')
          .where('status', isEqualTo: 'aktif')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = [...snapshot.data!.docs];

        // Sort client-side according to selected option
        docs.sort((a, b) {
          final ad = a.data();
          final bd = b.data();
          String aVal() {
            switch (_sort) {
              case SortOption.namaAsc:
              case SortOption.namaDesc:
                return (ad['nama'] ?? '').toString();
              case SortOption.jabatanAsc:
              case SortOption.jabatanDesc:
                return (ad['jabatan'] ?? '').toString();
            }
          }

          String bVal() {
            switch (_sort) {
              case SortOption.namaAsc:
              case SortOption.namaDesc:
                return (bd['nama'] ?? '').toString();
              case SortOption.jabatanAsc:
              case SortOption.jabatanDesc:
                return (bd['jabatan'] ?? '').toString();
            }
          }

          final cmp = aVal().toLowerCase().compareTo(bVal().toLowerCase());
          if (_sort == SortOption.namaDesc || _sort == SortOption.jabatanDesc) {
            return -cmp;
          }
          return cmp;
        });

        Widget sortControls() {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                const Text('Urutkan:'),
                const SizedBox(width: 12),
                DropdownButton<SortOption>(
                  value: _sort,
                  onChanged: (v) {
                    if (v != null) setState(() => _sort = v);
                  },
                  items: const [
                    DropdownMenuItem(
                      value: SortOption.namaAsc,
                      child: Text('Nama A–Z'),
                    ),
                    DropdownMenuItem(
                      value: SortOption.namaDesc,
                      child: Text('Nama Z–A'),
                    ),
                    DropdownMenuItem(
                      value: SortOption.jabatanAsc,
                      child: Text('Jabatan A–Z'),
                    ),
                    DropdownMenuItem(
                      value: SortOption.jabatanDesc,
                      child: Text('Jabatan Z–A'),
                    ),
                  ],
                ),
              ],
            ),
          );
        }

        // show sort controls above the list
        if (docs.isEmpty) {
          return const Center(
            child: Text('Tambahkan karyawan terlebih dahulu.'),
          );
        }

        return Column(
          children: [
            sortControls(),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: docs.length,
                itemBuilder: (context, i) {
                  final employee = docs[i];
                  final data = employee.data();
                  return Card(
                    child: ListTile(
                      title: Text(data['nama'] ?? '-'),
                      subtitle: Text(
                        '${data['jabatan'] ?? '-'}\nFoto dan lokasi GPS wajib dilampirkan.',
                      ),
                      isThreeLine: true,
                      trailing:
                          FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                            future: FirebaseFirestore.instance
                                .collection('absensi')
                                .doc(
                                  '${employee.id}_${DateFormat('yyyy-MM-dd').format(DateTime.now())}',
                                )
                                .get(),
                            builder: (context, snap) {
                              // While loading, show small placeholders
                              if (snap.connectionState ==
                                  ConnectionState.waiting) {
                                return Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    SizedBox(
                                      width: 36,
                                      height: 36,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    SizedBox(
                                      width: 36,
                                      height: 36,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ],
                                );
                              }

                              final doc = snap.data;
                              final already = doc?.exists ?? false;
                              final jamPulangSet =
                                  doc?.data()?['jamPulang'] != null;

                              final canMasuk = !already;
                              final canPulang = already && !jamPulangSet;

                              return Wrap(
                                spacing: 4,
                                children: [
                                  IconButton(
                                    tooltip: 'Absen masuk',
                                    onPressed: canMasuk
                                        ? () => openAbsensiForm(
                                            context,
                                            employee,
                                            AttendanceType.masuk,
                                          )
                                        : null,
                                    icon: Icon(
                                      Icons.login,
                                      color: canMasuk
                                          ? Colors.blue
                                          : Colors.grey,
                                    ),
                                  ),
                                  IconButton(
                                    tooltip: 'Absen pulang',
                                    onPressed: canPulang
                                        ? () => openAbsensiForm(
                                            context,
                                            employee,
                                            AttendanceType.pulang,
                                          )
                                        : null,
                                    icon: Icon(
                                      Icons.logout,
                                      color: canPulang
                                          ? Colors.blue
                                          : Colors.grey,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                    ),
                  );
                },
              ),
            ),
          ],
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
  static const _locationTimeout = Duration(seconds: 60);
  static const _networkTimeout = Duration(seconds: 60);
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
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _takePhoto() async {
    setState(() => _takingPhoto = true);
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.camera,
        // Ukuran dan kualitas yang lebih ringan agar foto cepat diupload
        // tanpa membuat proses absensi terlalu lama di jaringan lambat.
        maxWidth: 300,
        maxHeight: 400,
        imageQuality: 35,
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
        _message(
          'GPS belum mendapatkan lokasi. Coba di area terbuka lalu ulangi.',
        );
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
    const maxSize = 150 * 1024;
    final originalBytes = _photoBytes ?? await _photo!.readAsBytes();
    final decoded = img.decodeImage(originalBytes);
    if (decoded == null) {
      throw StateError('Format foto tidak didukung.');
    }

    var photo = decoded;

    // Kompresi bertahap agar foto tetap terbaca dan upload lebih cepat.
    for (var resizeAttempt = 0; resizeAttempt < 6; resizeAttempt++) {
      for (var quality = 80; quality >= 20; quality -= 10) {
        final bytes = Uint8List.fromList(
          img.encodeJpg(photo, quality: quality),
        );
        if (bytes.lengthInBytes <= maxSize) return bytes;
      }
      photo = img.copyResize(photo, width: (photo.width * 0.75).round());
    }

    throw StateError('Foto tidak dapat dikompresi hingga 150 KB.');
  }

  Future<String> _uploadPhoto(String attendanceId) async {
    final settingsDoc = await FirebaseFirestore.instance
        .doc('settings/attendance')
        .get();
    final settings = settingsDoc.data() ?? <String, dynamic>{};

    final cloudName = (settings['cloud_name'] as String? ?? /*'xcyf8oxc'*/ '')
        .trim();
    final uploadPreset =
        (settings['cloudinary_upload_preset'] as String? ?? /*'Absensi-mbg'*/
                '')
            .trim();

    if (cloudName.isEmpty || uploadPreset.isEmpty) {
      throw StateError(
        'Konfigurasi Cloudinary belum diisi. Isi Cloud Name dan Upload Preset di pengaturan.',
      );
    }

    final bytes = await _compressPhoto();

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/image/upload',
    );

    final request = http.MultipartRequest('POST', uri);

    request.fields['upload_preset'] = uploadPreset;

    // Folder foto absensi
    request.fields['folder'] = 'absensi/$attendanceId';

    // Nama file
    request.fields['public_id'] = _label;

    request.files.add(
      http.MultipartFile.fromBytes('file', bytes, filename: '$_label.jpg'),
    );

    final streamedResponse = await request.send().timeout(_networkTimeout);

    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError(
        'Upload foto gagal (${response.statusCode}): ${response.body}',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;

    final secureUrl = data['secure_url'];

    if (secureUrl == null || secureUrl is! String || secureUrl.isEmpty) {
      throw StateError('Cloudinary tidak mengembalikan URL foto.');
    }

    return secureUrl;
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
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        _message('Tidak ada pengguna yang masuk. Silakan login ulang.');
        return;
      }

      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      final udata = userDoc.data();
      if (udata == null) {
        _message('Profil pengguna tidak ditemukan. Silakan login ulang.');
        return;
      }

      final role = udata['role'] as String?;

      if (isSelfAttendanceRole(role)) {
        final linkedId = (udata['karyawanId'] as String?)?.trim();
        if (linkedId == null) {
          _message(
            'Akun Anda belum diaktifkan sebagai karyawan. Hubungi owner.',
          );
          return;
        }
        if (linkedId != widget.employee.id) {
          _message(
            'Akun Anda tidak terkait dengan data karyawan ini. Periksa tautan aktivasi atau hubungi owner.',
          );
          return;
        }
      } else if (role == 'owner' || role == 'staff') {
        // pemilik atau staf dapat mengirim/memperbarui absensi untuk karyawan
      } else {
        _message('Akun Anda tidak memiliki izin absensi.');
        return;
      }
      if (!_isMasuk) {
        // A first check-in has no document to read yet. Reading it first would
        // be denied by the ownership rule because resource.data does not exist.
        final existing = await ref.get().timeout(_networkTimeout);
        if (!existing.exists) {
          _message('Belum ada absen masuk hari ini.');
          return;
        }
        if (existing.data()?['jamPulang'] != null) {
          _message('Karyawan sudah absen pulang.');
          return;
        }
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

      final employeeData = widget.employee.data() ?? <String, dynamic>{};
      final employeeName = employeeData['nama'] ?? 'Karyawan';
      final jabatanSnapshot =
          (employeeData['jabatan'] ??
                  employeeData['devisi'] ??
                  employeeData['divisi'] ??
                  '-')
              .toString();
      final devisiSnapshot =
          (employeeData['devisi'] ??
                  employeeData['divisi'] ??
                  employeeData['jabatan'] ??
                  '-')
              .toString();
      final divisiSnapshot =
          (employeeData['divisi'] ??
                  employeeData['devisi'] ??
                  employeeData['jabatan'] ??
                  '-')
              .toString();

      if (_isMasuk) {
        await ref
            .set({
              'karyawanId': widget.employee.id,
              'nama': employeeName,
              'jabatan': jabatanSnapshot,
              'devisi': devisiSnapshot,
              'divisi': divisiSnapshot,
              'tanggalKey': _todayKey,
              'tanggal': Timestamp.fromDate(
                DateTime(now.year, now.month, now.day),
              ),
              'jamMasuk': Timestamp.fromDate(now),
              'jamPulang': null,
              'fotoMasukUrl': photoUrl,
              'lokasiMasuk': location,
              'status': 'hadir',
              'createdAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            })
            .timeout(_networkTimeout);
      } else {
        // Rules require request.resource.data.karyawanId to match resource.data.karyawanId
        // Include `karyawanId` in the update so Firestore rules allow the write.
        await ref
            .update({
              'karyawanId': widget.employee.id,
              'jamPulang': Timestamp.fromDate(now),
              'fotoPulangUrl': photoUrl,
              'lokasiPulang': location,
              'updatedAt': FieldValue.serverTimestamp(),
            })
            .timeout(_networkTimeout);
      }

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$employeeName berhasil absen $_label.')),
        );
      }
    } on TimeoutException {
      if (mounted) {
        _message(
          'Proses terlalu lama. Periksa koneksi internet lalu coba lagi.',
        );
      }
    } on FirebaseException catch (e) {
      // Tampilkan pesan error Firebase agar lebih mudah didiagnosis.
      // Cetak juga ke console untuk debugging pada development.
      // Contoh: permission-denied
      // ignore: avoid_print
      print('FirebaseException during attendance save: ${e.code} ${e.message}');
      if (mounted) {
        _message(
          e.message ??
              'Gagal menyimpan data absensi. Periksa koneksi dan Firestore.',
        );
      }
    } on StateError catch (e) {
      if (mounted) {
        _message(e.message);
      }
    } catch (_) {
      if (mounted) {
        _message('Gagal mengirim bukti absensi. Coba lagi.');
      }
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
            Text(
              'Absen ${_label[0].toUpperCase()}${_label.substring(1)}',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(widget.employee.data()?['nama'] ?? '-'),
            const SizedBox(height: 20),
            OutlinedButton.icon(
              onPressed: _takingPhoto || _saving ? null : _takePhoto,
              icon: _takingPhoto
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      _photo == null
                          ? Icons.camera_alt_outlined
                          : Icons.check_circle,
                    ),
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
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      _position == null
                          ? Icons.my_location_outlined
                          : Icons.check_circle,
                    ),
              label: Text(
                _position == null
                    ? 'Ambil lokasi GPS'
                    : '${_position!.latitude.toStringAsFixed(6)}, ${_position!.longitude.toStringAsFixed(6)}',
              ),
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
                      target: LatLng(_position!.latitude, _position!.longitude),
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
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.send),
              label: Text(_saving ? 'Mengirim...' : 'Kirim absensi'),
            ),
          ],
        ),
      ),
    );
  }
}
