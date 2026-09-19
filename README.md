# Lmdigital Absensi — Flutter Tahap 1

Fitur:
- Login email/password
- Registrasi pemilik
- Dashboard
- Tambah/edit/nonaktifkan karyawan
- Absen masuk dan pulang dengan foto kamera dan lokasi GPS
- Riwayat absensi
- Data satu usaha saja

## 1. Buat project Flutter

Jika ingin memakai project ini sebagai dasar, ekstrak lalu jalankan:

```bash
flutter pub get
```

## 2. Hubungkan Firebase

Install FlutterFire CLI jika belum ada, lalu dari folder project:

```bash
firebase login
flutterfire configure
```

Pilih project Firebase Anda dan platform yang diperlukan. Perintah tersebut akan menghasilkan `lib/firebase_options.dart`.

## 3. Firebase Console

Aktifkan:
- Authentication > Sign-in method > Email/Password
- Firestore Database
- Storage (untuk menyimpan foto bukti absensi)
- Extensions > **Trigger Email** (`firebase/firestore-send-email`) dengan
  koleksi pemicu bernama `mail` dan penyedia SMTP yang akan mengirim email.
- Google Maps SDK for Android, lalu buat API key yang dibatasi untuk package
  `com.lmdigital.absensi`. Ganti `YOUR_GOOGLE_MAPS_API_KEY` pada
  `android/app/src/main/AndroidManifest.xml` agar peta titik absensi tampil.

Pasang ekstensi tersebut sekali untuk project Firebase, lalu isi kredensial SMTP
sesuai penyedia email yang digunakan:

```bash
firebase ext:install firebase/firestore-send-email --project absensi-a82d8
```

## 4. Rules

Deploy rules Firestore dan Storage dari Firebase CLI. Konfigurasi proyek pada
`firebase.json` sudah menunjuk ke `firestore.rules`, termasuk izin owner untuk
membuat dokumen antrean `mail` yang dipakai oleh Trigger Email:

```bash
firebase init firestore
firebase deploy --only firestore:rules,storage
```

Jika muncul `Missing or insufficient permissions` saat menambah karyawan,
pastikan perintah deploy di atas sudah selesai pada project yang benar dan akun
yang dipakai aplikasi memiliki profil `users/{uid}` dengan `role: 'owner'`.

## 5. Menjalankan

```bash
flutter run
```

## Catatan desain akun

Pada tahap ini registrasi pertama membuat akun `owner`.

Karyawan dibuat oleh owner sebagai data karyawan. Untuk tahap berikutnya kita bisa menambahkan mekanisme akun/login karyawan yang lebih ketat (misalnya invitation/Cloud Functions), tanpa menyimpan password karyawan di Firestore.

## Struktur koleksi

users/{uid}
  nama, email, role, createdAt

karyawan/{id}
  nama, email, noHp, jabatan, gaji, status, createdAt

absensi/{id}
  karyawanId, tanggalKey, tanggal, jamMasuk, jamPulang, status, createdAt, updatedAt
  fotoMasukUrl, lokasiMasuk { latitude, longitude, accuracy, recordedAt }
  fotoPulangUrl, lokasiPulang { latitude, longitude, accuracy, recordedAt }

`tanggalKey` memakai format YYYY-MM-DD sehingga satu karyawan memiliki satu dokumen absensi per hari.
Foto masuk dan pulang dikompresi otomatis hingga maksimal 200 KB, lalu disimpan
di Firebase Storage pada `absensi/{id}/`.

## Absensi mandiri relawan/karyawan

1. Owner menambahkan karyawan **aktif** dengan email yang akan dipakai relawan.
2. Saat karyawan baru disimpan, aplikasi mengantrikan **link aktivasi** ke email
   karyawan. Owner juga dapat memilih **Kirim link aktivasi** dari menu karyawan
   aktif untuk mengirim ulang.
3. Relawan membuka link dari email. Kode akses dan email akan terisi otomatis,
   lalu relawan membuat password minimal 6 karakter.
4. Setelah login, relawan hanya melihat halaman **Absensi Saya** untuk absen masuk/pulang miliknya sendiri. Foto kamera dan lokasi GPS tetap wajib.

Rules Firestore dan Storage membatasi relawan pada data karyawan serta berkas foto absensinya sendiri.

> Sebelum fitur ini digunakan, pasang dan konfigurasi ekstensi Firebase Trigger
> Email dengan koleksi `mail`. Ekstensi tersebut yang mengirim dokumen antrean
> email dari aplikasi ke alamat relawan.
