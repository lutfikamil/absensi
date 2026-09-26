# Absensi Relawan / Absensi Karyawan

Aplikasi absensi berbasis Flutter dan Firebase untuk mengelola data karyawan, absensi harian, laporan, serta pengaturan usaha. Aplikasi ini mendukung beberapa role pengguna seperti owner, staff, dan karyawan/relawan, dengan fitur absensi yang terintegrasi dengan foto, lokasi GPS, dan laporan otomatis.

## Fitur utama

- Login dan registrasi pengguna
  - Login menggunakan email dan password
  - Registrasi akun owner
  - Alur aktivasi akun karyawan melalui email

- Manajemen karyawan
  - Tambah data karyawan
  - Edit data karyawan
  - Nonaktifkan/aktifkan status karyawan
  - Mengelola jabatan dan informasi kontak

- Absensi dengan verifikasi
  - Absen masuk dan pulang
  - Mengambil foto bukti absensi dari kamera
  - Mengambil lokasi GPS saat absensi
  - Validasi data absensi harian

- Dashboard dan monitoring
  - Ringkasan aktivitas absensi
  - Tampilan statistik karyawan dan absensi
  - Informasi status usaha secara umum

- Riwayat absensi
  - Melihat data absensi per karyawan
  - Menampilkan status absensi harian
  - Menyimpan histori ke Firebase Firestore

- Laporan
  - Laporan global absensi
  - Laporan detail per karyawan
  - Laporan limbah (misalnya limbah nasi, lauk, sayur)
  - Laporan paket makanan (kurang/lebih serta keterangan)
  - Export laporan ke format Excel

- Role-based access
  - Owner: mengelola seluruh data dan pengaturan
  - Staff: melihat dashboard serta mengelola absensi dan laporan operasional
  - Karyawan/relawan: melakukan absensi dan laporan tugas tertentu yang relevan dengan jabatan

Hak akses navigasi didefinisikan secara terpusat di `lib/access_roles.dart`.
Saat menambah fitur baru, tambahkan izin dan tujuan navigasinya di sana agar
tampilan aplikasi dan batas akses setiap role tetap konsisten.

Karyawan baru berstatus **Menunggu aktivasi**. Status berubah menjadi **Aktif**
hanya setelah karyawan menyelesaikan registrasi dari link aktivasi yang dikirim
owner; sebelum itu absensi mandiri tidak dapat digunakan.

- Pengaturan aplikasi
  - Pengaturan usaha dan profil aplikasi
  - Tata kelola data terkait sistem absensi

- Integrasi Firebase
  - Firebase Authentication
  - Cloud Firestore
  - Firebase Storage
  - Trigger email untuk aktivasi akun

## Teknologi yang digunakan

- Flutter
- Dart
- Firebase Authentication
- Cloud Firestore
- Firebase Storage
- Geolocator
- Google Maps Flutter
- Image Picker
- Intl
- Excel

## Struktur aplikasi

```text
absensi/
├── android/                  # Project Android
├── lib/
│   ├── main.dart             # Entry point aplikasi
│   ├── home_page.dart        # Navigasi role owner/staff/employee
│   ├── dashboard_page.dart   # Dashboard utama
│   ├── karyawan_page.dart    # Manajemen karyawan
│   ├── absensi_page.dart     # Halaman absensi
│   ├── riwayat_page.dart     # Riwayat absensi
│   ├── laporan_page.dart     # Laporan absensi dan data laporan
│   ├── laporan_data.dart     # Logika ekspor dan agregasi laporan
│   ├── laporan_limbah_dialog.dart
│   ├── laporan_edit_dialog.dart
│   ├── laporan_paket.dart    # Laporan paket makanan
│   ├── pengaturan_page.dart  # Pengaturan aplikasi
│   ├── login_page.dart       # Login
│   ├── register_page.dart    # Registrasi akun
│   ├── firebase_options.dart # Konfigurasi Firebase
│   └── ...
├── firestore.rules           # Aturan keamanan Firestore
├── storage.rules             # Aturan keamanan storage
├── firebase.json             # Konfigurasi Firebase
├── pubspec.yaml              # Dependensi Flutter
├── analysis_options.yaml
├── README.md
└── ...
```

## Role pengguna

### Owner
- Mengelola karyawan
- Melihat seluruh laporan
- Mengatur sistem dan akses
- Mengaktifkan atau menonaktifkan akun karyawan

### Staff
- Mengawasi absensi dan laporan
- Mengakses dashboard dan laporan utama

### Karyawan / Relawan
- Melakukan absensi masuk dan pulang
- Melihat absensi miliknya sendiri
- Mengisi laporan yang relevan dengan tugasnya, seperti limbah atau paket makanan sesuai jabatan

## Persyaratan lingkungan

Sebelum menjalankan aplikasi, pastikan sudah terpasang:

- Flutter SDK
- Dart SDK
- Firebase CLI
- Android Studio / emulator atau device Android
- Akun Firebase aktif

## Cara menjalankan

1. Clone repository:

```bash
git clone <url-repository>
cd absensi
```

2. Install dependency Flutter:

```bash
flutter pub get
```

3. Konfigurasi Firebase:

```bash
firebase login
flutterfire configure
```

Perintah di atas akan menghasilkan file `lib/firebase_options.dart` sesuai proyek Firebase yang dipilih.

4. Jalankan aplikasi:

```bash
flutter run
```

## Setup Firebase

Aktifkan layanan berikut di Firebase Console:

- Authentication
  - Sign-in method: Email/Password
- Firestore Database
- Firebase Storage
- Google Maps SDK untuk Android
- Trigger Email extension (`firebase/firestore-send-email`) jika diperlukan untuk alur aktivasi email

Pastikan juga Anda sudah menambahkan API key Google Maps pada Android manifest apabila fitur lokasi/Google Maps digunakan.

## Aturan keamanan

Project ini sudah menyediakan aturan keamanan pada:

- `firestore.rules`
- `storage.rules`

Untuk menerapkan aturan tersebut ke Firebase, jalankan:

```bash
firebase deploy --only firestore:rules,storage
```

> Setelah deploy versi ini, owner perlu membuka **Pengaturan → Cloudinary**
> sekali. Aplikasi akan memindahkan Cloud Name dan Upload Preset dari
> `settings/emailjs` ke `settings/attendance`, sehingga karyawan dapat membaca
> konfigurasi upload tanpa mendapat akses ke token EmailJS.

## Struktur data utama

### `users/{uid}`
- `nama`
- `email`
- `role`
- `createdAt`

Role absensi mandiri dapat bernilai `karyawan` (nilai untuk akun baru) atau
`relawan` (nilai lama yang tetap didukung). Keduanya harus memiliki
`karyawanId` yang menunjuk ke dokumen `karyawan` aktif miliknya.

### `karyawan/{id}`
- `nama`
- `email`
- `noHp`
- `jabatan`
- `gaji`
- `status`
- `createdAt`

### `absensi/{id}`
- `karyawanId`
- `tanggalKey`
- `tanggal`
- `jamMasuk`
- `jamPulang`
- `status`
- `fotoMasukUrl`
- `fotoPulangUrl`
- `lokasiMasuk`
- `lokasiPulang`
- `createdAt`
- `updatedAt`

### `settings/attendance`
- `cloud_name`
- `cloudinary_upload_preset`

Dokumen ini dapat dibaca oleh pengguna yang sudah login untuk mengunggah bukti
absensi. Kredensial EmailJS tetap disimpan terpisah di `settings/emailjs` dan
hanya dapat dibaca oleh owner.

### `laporan_limbah/{id}`
- `tanggal`
- `nama`
- `limbahNasi`
- `limbahLauk`
- `limbahSayur`
- `totalLimbah`

### `laporan_paket/{id}`
- `tanggal`
- `nama`
- `kurang`
- `lebih`
- `keterangan`

## Alur aktivasi karyawan

1. Owner menambahkan karyawan aktif dengan email yang valid.
2. Aplikasi mengirim link aktivasi ke email karyawan.
3. Karyawan membuka link aktivasi, mengisi password, dan login.
4. Setelah login, karyawan dapat melakukan absensi sesuai perannya.

## Catatan penting

- Pastikan akun Firebase yang dipakai memiliki izin yang cukup untuk deploy rules.
- Proyek ini menggunakan integrasi Firebase secara langsung, jadi konfigurasi Firebase harus sesuai sebelum dijalankan.
- Jika terjadi error `permission-denied`, biasanya terkait dengan konfigurasi Firestore rules atau peran akun pengguna yang belum sesuai.

## Lisensi

Aplikasi ini dibuat untuk kebutuhan operasional absensi dan pengelolaan data karyawan di satu usaha/organisasi.

---
