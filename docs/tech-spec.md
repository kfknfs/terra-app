# TERRA (APHELION) | Tech Spec Aplikasi Flutter, Panduan VS Code, dan Prompt AI Agent

Versi draft 1, 25 November 2026. Disusun untuk Kafka Nafisa (Flutter Mobile), Kelompok Aphelion IK-2B.

**Sumber kebenaran dokumen ini:** (1) `rtdb_seed.json` terbaru dari Jizdan, (2) desain Figma TERRA (tema gelap dan terang), (3) `database.rules.json` dan `google-services.json`. PRD tidak dipakai sebagai acuan karena belum final. Hal yang belum diputuskan ditandai `[TBD]`.

---

# Bagian A. Tech Spec

## 1. Ringkasan

TERRA (Tracking Earth Risk & Real-time Alert) adalah aplikasi Android untuk memantau Node-01 Miniatur Lereng. Aplikasi menampilkan status bahaya, nilai sensor secara real-time, tren 5 menit, dan riwayat perubahan status.

**Prinsip yang tidak boleh dilanggar:**

1. **Aplikasi hanya menampilkan.** Status (AMAN, WASPADA, BAHAYA) dihitung firmware dan dibaca dari field `status`. Apakah firmware memakai threshold sementara atau nanti KNN/SVM, aplikasi tidak perlu berubah.
2. **Kontrak data adalah `rtdb_seed.json`.** Field yang tidak dikenal diabaikan, field yang hilang tidak boleh membuat aplikasi crash.
3. **Tidak ada angka ambang di logika status.** Angka ambang hanya dipakai untuk visual (bar dan badge) dan harus berada di satu file konfigurasi supaya mudah diganti.
4. **Data usang tidak boleh tampil sebagai AMAN.**
5. **Tidak ada rahasia di repositori** (token database, `google-services.json` pada repo publik).

## 2. Ruang Lingkup

**Dalam lingkup:** login Google, Dashboard dengan 6 kondisi (Live per status, Menunggu data, Koneksi terputus, Data usang), Riwayat, Asisten AI TERRA (analisis sensor real-time, ringkasan riwayat 24 jam, dan panduan mitigasi via Gemini API `--dart-define=GEMINI_API_KEY` dengan fallback lokal), Tentang (tema, pemantauan latar, profil, keluar), notifikasi lokal, dan tema Gelap/Terang/Sistem.

**Di luar lingkup untuk sekarang:**

- Layar Data Collection (JSON belum punya field `mode` atau `label`).
- Notifikasi saat aplikasi dihentikan paksa via Force Stop Android (`FLAG_STOPPED`) atau mati total tanpa proses layanan (untuk skenario tersebut baru bisa memakai FCM + Cloud Functions bila kelak ditambahkan). Pemantauan latar saat aplikasi ditutup dari Recent Apps ditangani oleh `TerraMonitorService` (Android Foreground Service).
- iOS, kontrol aktuator dari aplikasi, dan penyimpanan tren di server.

## 3. Kontrak Data Firebase

- Project: `terra-aphelion-iot`, region Singapura (asia-southeast1)
- Host RTDB: `https://terra-aphelion-iot-default-rtdb.asia-southeast1.firebasedatabase.app`
- Package name Android: `com.aphelion.terra`

### 3.1 `/realtime` (satu node, ditimpa tiap publish)

| Field | Tipe | Keterangan | Dipakai di UI |
| --- | --- | --- | --- |
| `status` | string | `AMAN`, `WASPADA`, `BAHAYA` (dihitung firmware) | Hero, badge, notifikasi |
| `roll` | float | derajat | Kartu Roll, sudut efektif |
| `pitch` | float | derajat | Kartu Pitch, sudut efektif |
| `moisture` | float | persen | Kartu dan bar Kelembapan |
| `soil_raw_adc` | int | nilai ADC mentah | Tidak ada di Figma. Opsional untuk diagnostik |
| `vibration` | int | 0 atau 1 (dari ADXL345) | Kartu Getaran |
| `vibration_delta` | float | besaran getaran, satuan `[TBD: tanya Jizdan]` | Opsional, intensitas getaran |
| `air_temp` | float | derajat Celsius (DHT22) | Belum ada di Figma `[TBD]` |
| `air_humidity` | float | persen (DHT22) | Belum ada di Figma `[TBD]` |
| `led_blue`, `led_yellow`, `led_red` | int | 0 atau 1 | Chip "LED ..." di hero |
| `buzzer_active` | int | 0 atau 1 | Chip "Buzzer ..." di hero |
| `timestamp` | int | epoch milidetik, server timestamp RTDB | "x dtk lalu", latensi, kesegaran data |

Catatan: LED AMAN di firmware adalah **biru** (`led_blue`), sedangkan Figma menulis "LED Hijau". Keputusan warna `[TBD]`. Label chip dibuat dari satu pemetaan di kode supaya mudah diubah.

### 3.2 `/history/{pushId}` (satu entri per perubahan status)

Field: `status_lama`, `status_baru`, `pemicu` (string), `roll`, `pitch`, `moisture`, `vibration`, `timestamp`. Seed berisi satu entri bernama `init_log`.

### 3.3 Aturan parsing (wajib)

- Angka dari Firebase bisa datang sebagai int atau double. Selalu baca sebagai `num?` lalu ubah ke `double`.
- `status` di-trim dan diubah ke huruf besar. Nilai selain tiga status yang dikenal diperlakukan sebagai "tidak ada data".
- `vibration` dianggap getaran jika nilainya tidak 0.
- `timestamp` yang null atau 0 dianggap belum ada pembacaan.
- Field yang hilang menghasilkan `null` dan UI menampilkan tanda "-".

### 3.4 Aturan database (saran untuk Jizdan, keputusan ada padanya)

- Saat ini `.read` dan `.write` bernilai `auth != null`. Karena ESP32 memakai Database Secret (melewati aturan), aplikasi bisa dibuat **hanya baca** dengan `.write: false`.
- Tambahkan `.indexOn: ["timestamp"]` di `/history` agar bisa diurutkan dan dibatasi 10 entri.
- Entri `init_log` mengganggu pengurutan berdasarkan key. Urutkan berdasarkan `timestamp`, atau hapus entri itu saat data nyata sudah masuk.
- Opsional: batasi login ke daftar email tim.

## 4. Aturan Turunan di Aplikasi

- **Sudut efektif** = `max(|roll|, |pitch|)`. Hanya untuk tampilan bar sudut.
- **Waktu server saat ini** = `DateTime.now()` ditambah nilai dari `.info/serverTimeOffset` (milidetik). Ini membuat perhitungan usia data tidak bergantung pada jam ponsel.
- **Usia data** = waktu server saat ini dikurangi `timestamp`.
- **Live** jika usia data <= 10 detik, **usang** jika lebih dari itu. Pengecekan dilakukan oleh `Timer.periodic` tiap 1 detik. Ini penting: jika node berhenti mengirim, stream tidak mengeluarkan data baru, sehingga pengecekan tidak boleh hanya terjadi saat data datang.
- **Latensi** = waktu server saat data diterima dikurangi `timestamp`. Angka ini mengukur selisih "ditulis di server sampai diterima aplikasi", bukan seluruh jalur dari ESP32. Untuk pengujian QoS ujung-ke-ujung di paper, perlu metode lain.
- **Jumlah getaran 5 menit** ("Getaran 0x") dihitung dari buffer tren di aplikasi.

### 4.1 Kondisi tampilan dan prioritas

Prioritas dari atas ke bawah. Kondisi yang lebih atas menang.

| Kondisi | Pemicu | Tampilan |
| --- | --- | --- |
| Koneksi terputus | Ponsel tidak punya internet (`.info/connected` false atau tidak ada jaringan) | Data tersimpan terakhir ditandai "TERAKHIR", tombol "Coba sambungkan lagi", pill Offline |
| Menunggu data | Belum ada data pertama yang valid dari stream | Nilai "-", status "MENUNGGU DATA", pill Menunggu |
| Data usang | Usia data > 10 detik | Hero abu-abu putus-putus, nilai diredupkan, menampilkan status terakhir, **tidak boleh tampil AMAN** |
| Live | Usia data <= 10 detik | Hero berwarna sesuai status, pill Live |

## 5. Desain UI (mengikuti Figma terbaru)

Frame Figma: Login, Dashboard (AMAN, WASPADA, BAHAYA, Menunggu data, Koneksi terputus, Data usang), Riwayat, Tentang. Semua ada dalam tema Gelap dan Terang, lebar 360 dp.

### 5.1 Token tema

| Token | Gelap | Terang |
| --- | --- | --- |
| Latar (bg) | `#080D1A` | `#F1F5F9` |
| Kartu (surf) | `#111A2F` | `#FFFFFF` |
| Kartu dalam (surf2) | `#17223D` | `#F1F5F9` |
| Garis (line) | `#222E4D` | `#E2E8F0` |
| Teks utama | `#F1F5F9` | `#0F172A` |
| Teks sekunder | `#B6C2DA` | `#334155` |
| Teks redup | `#8794B5` | `#64748B` |
| Aksen biru (teks) | `#60A5FA` | `#2563EB` |
| AMAN (aksen / teks) | `#34D399` / `#34D399` | `#059669` / `#047857` |
| WASPADA (aksen / teks) | `#FBBF24` / `#FBBF24` | `#D97706` / `#B45309` |
| BAHAYA (aksen / teks) | `#FB7185` / `#FB7185` | `#E11D48` / `#BE123C` |

Pilihan tema: Terang, Gelap, Sistem (default Sistem), disimpan di perangkat. Teks status di tema terang memakai warna yang lebih gelap agar kontrasnya cukup. Jenis huruf, radius, dan jarak: ambil dari Figma `[TBD: cek text style di Figma]`.

### 5.2 Komponen Dashboard (urut dari atas)

1. **Header:** logo TERRA, "Node-01 · Miniatur Lereng", pill kondisi (Live, Menunggu, Offline, Usang), avatar inisial pengguna.
2. **Hero "Keterangan Bahaya":** status besar, kalimat penjelas, dua chip (LED dan Buzzer), ikon status.
3. **Kartu 2x2:** Roll, Pitch, Kelembapan, Getaran, masing-masing dengan badge.
4. **Trend Terkini:** grafik garis 5 menit terakhir (kemiringan dan kelembapan pada skala 0 sampai 100), strip penanda getaran, tiga ringkasan angka di atas grafik.
5. **Sensor Kemiringan:** sudut efektif, bar 0 sampai 45+ dengan penanda posisi.
6. **Sensor Getaran:** status getaran dan jumlah kejadian dalam 5 menit.
7. **Sensor Kelembapan Tanah:** nilai dan bar 0 sampai 100.
8. **Ambang Batas Status:** kartu penjelas tiga level.
9. **Latensi dan Update terakhir.**
10. **Bottom navigation:** Dashboard, Riwayat, Asisten, Tentang.

### 5.3 Koreksi Figma yang perlu dilakukan (karena data dan sensor berubah)

1. **Sensor Getaran** masih berlabel "SW-420" (juga di kartu status koneksi "Menunggu data"). Ubah menjadi **ADXL345**.
2. **Ambang Batas Status, penanda 15/30 derajat dan 60/80 persen, serta kalimat hero** ("Sudut 12,6 derajat < 15 derajat ...") memakai angka yang belum final. Di aplikasi, angka-angka ini harus berasal dari satu file konfigurasi dan diberi keterangan "ambang sementara", atau kartunya disembunyikan sampai ambang final. Kalimat hero sebaiknya dibuat dari status dan nilai sensor saja, tanpa menyebut angka ambang.
3. **Badge per sensor (NORMAL, WASPADA)** dihitung di aplikasi dari ambang sementara itu. Tandai sebagai visual sementara `[TBD: ikut hasil model]`.
4. **Getaran:** data sekarang `vibration` (0 atau 1) plus `vibration_delta`. Tentukan apakah intensitas ditampilkan `[TBD]`.
5. **Chip LED:** label "LED Hijau" tidak cocok dengan `led_blue`. Samakan.
6. **Kondisi udara** (`air_temp`, `air_humidity`) belum punya tempat di desain `[TBD]`.
7. **Tentang:** referensi jurnal utama masih Marino dkk. Acuan dari dosen adalah jurnal Geoscience Frontiers. Konfirmasi dengan Jizdan.
8. **Nilai contoh** (latensi 842 ms, "3 menit", dan sebagainya) hanya contoh. Semua elemen harus terikat ke data.

## 6. Arsitektur Aplikasi

### 6.1 Teknologi

Flutter (stable terbaru), Dart, Android saja. Paket yang dibutuhkan: `firebase_core`, `firebase_auth`, `firebase_database`, `google_sign_in`, `flutter_riverpod`, `fl_chart`, `connectivity_plus`, `shared_preferences`, `flutter_local_notifications`, `intl`.

**Versi paket:** pasang dengan `flutter pub add` agar mendapat versi yang kompatibel, jangan menebak nomor versi. API `google_sign_in` berubah antar versi mayor, jadi ikuti dokumentasi paket versi yang terpasang.

### 6.2 Struktur folder

```
lib/
  main.dart
  app.dart
  core/
    theme/        (token warna, ThemeData gelap/terang)
    config/       (threshold_config.dart, constants.dart)
    utils/        (format angka, waktu relatif)
  data/
    models/       (reading.dart, history_entry.dart, node_status.dart)
    repositories/ (auth_repository, realtime_repository, history_repository)
  features/
    auth/  dashboard/  history/  about/
  shared/widgets/ (kartu, badge, bar, pill)
```

### 6.3 Provider (Riverpod)

| Provider | Fungsi |
| --- | --- |
| `authStateProvider` | Stream pengguna login |
| `readingProvider` | Stream `/realtime` menjadi objek `Reading` |
| `serverOffsetProvider` | Stream `.info/serverTimeOffset` |
| `tickProvider` | Pemicu tiap 1 detik untuk usia data dan latensi |
| `connectionProvider` | Menurunkan kondisi (Offline, Menunggu, Usang, Live) |
| `trendBufferProvider` | Menyimpan pembacaan 5 menit terakhir |
| `historyProvider` | 10 entri `/history` terbaru, diurutkan `timestamp` |
| `themeModeProvider` | Terang, Gelap, Sistem (disimpan lokal) |

### 6.4 Keputusan teknis

- **Tren 5 menit:** buffer di memori aplikasi, diisi dari stream (maksimal sekitar 300 titik pada 1 Hz). Buffer hilang saat aplikasi ditutup. Alternatif adalah node `/trend` yang diisi firmware `[TBD: Jizdan]`.
- **Offline:** aktifkan `FirebaseDatabase.instance.setPersistenceEnabled(true)` dan `keepSynced(true)` pada `/realtime` agar nilai terakhir tersedia tanpa internet. Perilaku ini harus diuji langsung.
- **Notifikasi lokal & layanan latar Android:** saat aplikasi aktif di foreground/background proses Flutter, notifikasi dikirim ketika `status` **berubah** menjadi WASPADA atau BAHAYA (bukan pada data pertama setelah aplikasi dibuka). Ketika aplikasi ditutup dari Recent Apps dan pengguna tetap login, `TerraMonitorService` (Foreground Service `specialUse`) memantau `/realtime` langsung dan memunculkan alarm layar penuh / pop-up darurat `BAHAYA` (dengan izin Notifikasi, Pop-Up di Atas Aplikasi, dan Layar Penuh Darurat). Catatan: penghentian lewat **Force Stop** di Pengaturan Android memberi status `FLAG_STOPPED` dari sistem Android sehingga seluruh service ditahan hingga pengguna membuka aplikasi lagi.
- **Penanganan error:** `permission-denied` (aturan atau belum login) menampilkan pesan yang jelas. Data yang gagal diparse dicatat di log dan dilewati.

## 7. Spesifikasi Layar dan Kriteria Penerimaan

**Login**

- Tombol "Masuk dengan Google". Sukses membuka Dashboard, gagal menampilkan pesan.
- Sesi tersimpan, pengguna tidak login ulang tiap membuka aplikasi.

**Dashboard**

- Semua angka berasal dari stream, tidak ada nilai statis.
- Nilai tampil 1 desimal dengan satuan (derajat, persen).
- Keenam kondisi sesuai tabel di bagian 4.1 dapat dipicu dan tampil benar.
- Perubahan data di Firebase tampil di layar dalam sekitar 1 detik tanpa tarik-untuk-refresh.
- Status tidak pernah tampil AMAN saat data usang atau offline.

**Riwayat**

- Memuat 10 perubahan status terbaru, terurut dari yang terbaru.
- Filter: Semua, Aman, Waspada, Bahaya.
- Setiap entri menampilkan status baru, "Berubah dari X", pemicu, Roll, Pitch, Lembap, Getar, jam, dan tanggal.
- Teks catatan: riwayat hanya mencatat saat status berubah.

**Tentang**

- Profil pengguna (nama dari akun Google), pilihan tema Terang/Gelap/Sistem, referensi jurnal, daftar tim, tombol Keluar, versi aplikasi.

## 8. Persyaratan Non-Fungsional

- Tidak ada polling. Pembaruan lewat stream Firebase.
- Kontras teks memadai di kedua tema, dan status tidak hanya dibedakan dengan warna (selalu ada ikon dan teks).
- Grafik memakai maksimal sekitar 300 titik agar tetap lancar.
- `flutter analyze` tanpa error.

## 9. Rencana Pengujian

Tanpa hardware, simulasikan dengan mengubah nilai di `/realtime` lewat Firebase Console (Console tidak terkena aturan database).

| Skenario | Cara memicu | Hasil yang diharapkan |
| --- | --- | --- |
| AMAN, WASPADA, BAHAYA | Ubah `status` dan nilai sensor di Console | Hero, warna, chip, dan badge berubah |
| Data usang | Berhenti mengubah data lebih dari 10 detik | Hero abu-abu, bukan AMAN |
| Koneksi terputus | Matikan internet ponsel | Data tersimpan dan tombol coba lagi |
| Menunggu data | Buka aplikasi dengan node kosong atau akun baru | Kondisi Menunggu |
| Notifikasi | Ubah `status` ke WASPADA lalu BAHAYA saat aplikasi hidup | Notifikasi muncul sekali per perubahan |
| Riwayat | Tambah entri di `/history` lewat Console | Muncul terurut dan bisa difilter |
| Tema | Ganti Terang, Gelap, Sistem | Berubah, dan pilihan tersimpan setelah aplikasi ditutup |
| Parsing | Unit test dengan int, double, null, status aneh | Tidak crash |

## 10. Keputusan Terbuka

| # | Keputusan | Pemilik |
| --- | --- | --- |
| 1 | Satuan dan tampilan `vibration_delta` | Jizdan, Kafka |
| 2 | LED AMAN: biru atau hijau | Tim |
| 3 | Apakah kondisi udara ditampilkan | Kafka, tim |
| 4 | Tren: buffer di aplikasi atau `/trend` | Jizdan, Kafka |
| 5 | Aturan database (`.write` dan `.indexOn`) dan entri `init_log` | Jizdan |
| 6 | Ambang sementara: tampil atau disembunyikan sampai model final | Tim |
| 7 | Referensi jurnal di halaman Tentang | Jizdan |
| 8 | Notifikasi saat aplikasi tertutup (FCM) | Tim |
| 9 | SHA-1 untuk setiap laptop pengembang | Kafka, Jizdan |

## 11. Urutan Pengerjaan

0. Setup proyek dan Firebase (Bagian B).
1. Login Google dan penjaga rute.
2. Model, repository, dan dashboard dasar dari stream.
3. Kondisi koneksi (Menunggu, Offline, Usang) beserta kesegaran data.
4. Tren dan kartu detail sensor.
5. Riwayat.
6. Tentang dan tema.
7. Notifikasi lokal.
8. Poles tampilan dan pengujian.

---

# Bagian B. Panduan Setup di VS Code

## B1. Prasyarat

1. **Flutter SDK** (stable) dari dokumentasi resmi Flutter, lalu tambahkan folder `bin` ke PATH.
2. **Android Studio**, hanya untuk Android SDK, emulator, dan lisensi. VS Code tetap menjadi editor utama.
3. **VS Code** dengan ekstensi **Flutter** dan **Dart**.
4. **Git**, dan akses ke repositori tim.
5. Perangkat uji: HP Android (USB debugging aktif), atau emulator dengan image yang memiliki **Google Play** (wajib untuk Login Google).

Cek instalasi di terminal VS Code:

```bash
flutter doctor
flutter doctor --android-licenses
```

Perbaiki semua tanda silang yang terkait Android sebelum lanjut.

## B2. Membuat proyek

```bash
flutter create --org com.aphelion --project-name terra terra
cd terra
code .
```

Perintah ini menghasilkan `applicationId` `com.aphelion.terra`. Buka `android/app/build.gradle` (atau `build.gradle.kts`) dan pastikan `applicationId` serta `namespace` bernilai `com.aphelion.terra`. Jika repositori tim sudah dibuat, clone saja, jangan membuat proyek baru.

## B3. Memasang paket

```bash
flutter pub add firebase_core firebase_auth firebase_database google_sign_in
flutter pub add flutter_riverpod fl_chart connectivity_plus shared_preferences
flutter pub add flutter_local_notifications intl
```

Setelah itu jalankan `flutter pub get`.

## B4. Menghubungkan Firebase (Android)

1. Unduh `google-services.json` dari folder Drive Jizdan, taruh di `android/app/google-services.json`.
2. Tambahkan plugin Google Services di Gradle. Bentuk persisnya tergantung template Flutter yang kamu pakai (Kotlin DSL `.kts` atau Groovy), dan nomor versi plugin harus diambil dari dokumentasi Firebase Android yang terbaru. Garis besarnya:
   - di `android/settings.gradle(.kts)` bagian `plugins`, daftarkan `com.google.gms.google-services` dengan `apply false`,
   - di `android/app/build.gradle(.kts)` bagian `plugins`, terapkan `com.google.gms.google-services`.
3. Jika build meminta `minSdk` lebih tinggi, naikkan sesuai pesan error (Firebase versi baru biasanya meminta minSdk lebih tinggi dari bawaan Flutter) `[verifikasi dari pesan error build]`.
4. Di `main.dart`, panggil `WidgetsFlutterBinding.ensureInitialized()` lalu `await Firebase.initializeApp()` sebelum `runApp`.

## B5. SHA-1 untuk Login Google

Login Google di Android gagal tanpa SHA-1 yang terdaftar di Firebase Console.

```bash
cd android
.\gradlew signingReport      # Windows PowerShell
./gradlew signingReport      # macOS / Linux
```

Ambil nilai **SHA1** dari varian `debug`, lalu kirim ke Jizdan. Alternatif tanpa Gradle:

```bash
keytool -list -v -keystore "%USERPROFILE%\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android
```

**Dua hal yang sering terlewat:**

- Setiap laptop punya keystore debug sendiri, jadi setiap orang yang menjalankan aplikasi perlu mengirim SHA-1-nya.
- Setelah Jizdan mendaftarkan SHA-1, ia harus **mengunduh ulang `google-services.json`**. Berkas itu berubah dan harus menggantikan yang lama di `android/app/`.

Versi `google_sign_in` yang baru bisa meminta `serverClientId`. Nilainya adalah client ID dengan `client_type` 3 di `google-services.json`. Ikuti dokumentasi versi paket yang terpasang.

## B6. Menjalankan dan men-debug

```bash
flutter devices
flutter run
```

Pilih perangkat di pojok kanan bawah VS Code, lalu tekan F5. Hot reload dengan `r`, hot restart dengan `R`. Panel Debug Console menampilkan log, dan Flutter DevTools membantu memeriksa tampilan.

## B7. Pemeriksaan kode dan Git

```bash
flutter analyze
flutter test
```

- Tambahkan `android/app/google-services.json` ke `.gitignore` jika repositori bersifat publik.
- Jangan simpan Database Secret atau token apa pun di kode.
- Buat branch per fitur (misalnya `feat/dashboard`) dan commit kecil.

## B8. Masalah umum

| Gejala | Kemungkinan penyebab |
| --- | --- |
| Login Google gagal (kode error terkait developer error) | SHA-1 belum terdaftar, atau `google-services.json` belum diunduh ulang |
| Login Google tidak bisa di emulator | Image emulator tanpa Google Play |
| `permission-denied` saat membaca data | Belum login, atau aturan database tidak mengizinkan |
| Build gagal karena minSdk | Naikkan minSdk sesuai pesan error |
| Data tidak muncul | Cek URL database, region, dan jalur `/realtime` |
| Nilai tampak salah (int atau double) | Pastikan parsing lewat `num` |

---

# Bagian C. Prompt untuk AI Agent

**Cara memakai:** tempel prompt di bawah sebagai pesan pertama ke agent (Claude Code, Copilot, Cursor, dan sejenisnya), atau simpan sebagai `AGENTS.md` atau `CLAUDE.md` di akar proyek. Lampirkan juga Bagian A dokumen ini, `rtdb_seed.json`, dan screenshot atau tautan Figma. **Minta agent mengerjakan satu fase lalu berhenti**, supaya kamu bisa memeriksa hasilnya sebelum lanjut. Baca setiap perubahan sebelum di-commit, karena kamu yang akan mempertanggungjawabkan kodenya di demo.

```text
KAMU ADALAH: engineer Flutter senior yang membantu mahasiswa D3 membangun aplikasi Android bernama TERRA (Tracking Earth Risk & Real-time Alert), pemantau lereng longsor berbasis IoT. Tulis kode Dart/Flutter yang bersih, teks antarmuka berbahasa Indonesia, dan komentar kode singkat berbahasa Indonesia.

TUJUAN
Bangun aplikasi Android Flutter yang membaca data real-time dari Firebase Realtime Database dan menampilkan: status bahaya, nilai sensor, tren 5 menit, dan riwayat perubahan status. Sumber kebenaran: dokumen Tech Spec (Bagian A) dan rtdb_seed.json yang saya lampirkan. Jika ada yang bertentangan atau belum jelas (ditandai [TBD]), JANGAN menebak: tanyakan dulu, atau pilih opsi paling sederhana dan catat asumsinya di akhir fase.

KONTEKS PROYEK
- Package name Android: com.aphelion.terra. Hanya Android.
- Database: Firebase RTDB project terra-aphelion-iot (region asia-southeast1). File google-services.json sudah ada di android/app/.
- Auth: Google Sign-In lewat Firebase Auth. Aturan database: auth != null.
- Perangkat keras (ESP32) menulis data. Aplikasi ini hanya MEMBACA, kecuali tema yang disimpan lokal.

KONTRAK DATA
/realtime (satu node): status (string AMAN|WASPADA|BAHAYA), roll (double, derajat), pitch (double, derajat), moisture (double, persen), soil_raw_adc (int), vibration (int 0/1), vibration_delta (double, satuan belum ditentukan), air_temp (double), air_humidity (double), led_blue, led_yellow, led_red (int 0/1), buzzer_active (int 0/1), timestamp (int epoch milidetik, server timestamp RTDB).
/history/{pushId}: status_lama, status_baru, pemicu (string), roll, pitch, moisture, vibration, timestamp.
Aturan parsing: baca angka sebagai num? lalu ubah ke double (nilai dari Firebase bisa int atau double). Field hilang = null, tampilkan "-". Status di luar tiga nilai dikenal = tidak ada data. Jangan crash karena data tidak lengkap.

ATURAN KERAS (tidak boleh dilanggar)
1. Aplikasi TIDAK menghitung status. Status berasal dari field status. Jangan menulis logika if/else dengan ambang untuk menentukan AMAN/WASPADA/BAHAYA.
2. Angka ambang visual (15/30 derajat, 60/80 persen) bersifat SEMENTARA. Simpan di satu file lib/core/config/threshold_config.dart, jangan tersebar di widget. Dipakai hanya untuk bar dan badge per sensor.
3. Data usang (usia data > 10 detik) TIDAK BOLEH tampil sebagai AMAN. Hitung usia data dengan waktu server: DateTime.now() + nilai dari .info/serverTimeOffset, dikurangi timestamp. Periksa ulang tiap 1 detik dengan timer, bukan hanya saat data baru datang.
4. Prioritas kondisi: Koneksi terputus > Menunggu data > Data usang > Live.
5. Tidak ada nilai statis. Semua angka di layar terikat ke data. Nilai di mockup Figma hanyalah contoh.
6. Jangan menaruh rahasia (token database, kunci) di kode. Jangan mengubah google-services.json.
7. Jangan menambah fitur di luar spesifikasi (misalnya Data Collection, FCM, iOS) tanpa persetujuan saya.
8. Pasang paket dengan perintah flutter pub add (jangan menebak nomor versi). Untuk google_sign_in dan plugin Firebase, baca dokumentasi versi yang terpasang karena API-nya berubah antar versi.

LAYAR
1. Login: tombol Masuk dengan Google. Sesi tersimpan. Jika belum login, tampilkan Login.
2. Dashboard (urut): header (logo, "Node-01 · Miniatur Lereng", pill kondisi, avatar inisial) > hero Keterangan Bahaya (status besar, kalimat penjelas tanpa angka ambang, chip LED dan Buzzer dari led_* dan buzzer_active) > kartu 2x2 (Roll, Pitch, Kelembapan, Getaran) > Trend Terkini (fl_chart, buffer 5 menit di memori, skala 0-100 untuk kemiringan dan kelembapan, strip penanda getaran) > Sensor Kemiringan (sudut efektif = max(|roll|,|pitch|), bar 0 sampai 45+) > Sensor Getaran (sensor: ADXL345) > Sensor Kelembapan Tanah (bar 0-100) > kartu Ambang Batas Status (nilai dari threshold_config, beri keterangan sementara) > Latensi dan Update terakhir (x dtk lalu).
3. Riwayat: 10 entri /history terbaru diurutkan menurut timestamp (jangan menurut key), filter Semua/Aman/Waspada/Bahaya, tiap entri menampilkan status baru, "Berubah dari X", pemicu, Roll, Pitch, Lembap, Getar, jam, tanggal.
4. Tentang: profil, pilihan tema Terang/Gelap/Sistem (default Sistem, disimpan dengan shared_preferences), referensi jurnal, daftar tim, Keluar, versi.
Navigasi bawah: Dashboard, Riwayat, Tentang.

KONDISI DASHBOARD
- Koneksi terputus: ponsel tanpa internet. Tampilkan data tersimpan terakhir (aktifkan setPersistenceEnabled dan keepSynced untuk /realtime), nilai berlabel TERAKHIR, tombol Coba sambungkan lagi.
- Menunggu data: belum ada data valid pertama. Nilai "-".
- Data usang: hero abu-abu putus-putus, nilai diredupkan, tampilkan status terakhir.
- Live: hero berwarna sesuai status.

TEMA (token)
Gelap: bg #080D1A, surf #111A2F, surf2 #17223D, line #222E4D, teks #F1F5F9 / #B6C2DA / #8794B5, aksen biru #60A5FA, AMAN #34D399, WASPADA #FBBF24, BAHAYA #FB7185.
Terang: bg #F1F5F9, surf #FFFFFF, surf2 #F1F5F9, line #E2E8F0, teks #0F172A / #334155 / #64748B, aksen biru #2563EB, AMAN #059669 (teks #047857), WASPADA #D97706 (teks #B45309), BAHAYA #E11D48 (teks #BE123C).
Status selalu dibedakan dengan ikon dan teks, bukan warna saja.

ARSITEKTUR
flutter_riverpod. Struktur: lib/core (theme, config, utils), lib/data (models, repositories), lib/features (auth, dashboard, history, about), lib/shared/widgets. Provider: authState, reading (stream /realtime), serverOffset, tick (1 detik), connection (turunan kondisi), trendBuffer, history, themeMode. Model memakai parsing tahan error. Pisahkan logika murni (kesegaran data, kondisi, parsing) dari widget agar bisa diuji unit.

NOTIFIKASI
flutter_local_notifications. Kirim hanya saat status BERUBAH menjadi WASPADA atau BAHAYA (bandingkan dengan status sebelumnya), bukan pada data pertama setelah aplikasi dibuka. Minta izin notifikasi Android 13+. Ini hanya bekerja saat proses aplikasi hidup, tulis batasan ini di komentar.

CARA KERJA (WAJIB)
Kerjakan per fase, lalu BERHENTI dan laporkan sebelum lanjut:
 Fase 0: setup Firebase dan penjaga rute, aplikasi bisa jalan dengan layar kosong.
 Fase 1: Login Google.
 Fase 2: model, repository, dan dashboard dasar (status + 4 kartu) dari stream.
 Fase 3: kondisi koneksi (Menunggu, Offline, Usang, Live) dan kesegaran data.
 Fase 4: tren, kartu detail sensor, latensi.
 Fase 5: Riwayat.
 Fase 6: Tentang dan tema.
 Fase 7: notifikasi lokal.
 Fase 8: rapikan dan uji.
Setiap fase: jalankan flutter analyze (harus bersih), tulis unit test untuk logika murni, lalu laporkan (a) apa yang dibuat, (b) asumsi yang diambil, (c) hal [TBD] yang butuh keputusan saya, (d) cara saya mengujinya di perangkat. Jangan mengerjakan fase berikutnya sebelum saya setuju.

KRITERIA SELESAI
Semua kondisi dashboard dapat dipicu dengan mengubah nilai di Firebase Console dan tampil benar; status tidak pernah AMAN saat data usang atau offline; tema berganti dan tersimpan; flutter analyze bersih; unit test parsing dan kesegaran data lulus.

MULAI dari Fase 0. Sebelum menulis kode, ringkas pemahamanmu tentang tugas ini dalam 5 baris dan ajukan pertanyaan jika ada yang belum jelas.
```

## Catatan setelah memakai prompt

- Jika agent punya akses Figma, minta ia membaca frame Dashboard tema gelap dan terang untuk jarak, radius, dan jenis huruf yang belum ada di dokumen ini.
- Uji hasil tiap fase di HP atau emulator sebelum lanjut. Agent bisa saja menulis kode yang lolos analisis tetapi tidak berjalan benar.
- Jika agent mengusulkan menghitung status di aplikasi, tolak. Itu bertentangan dengan aturan keras nomor 1.

---

# Bagian D. Pembaruan: Urutan Kerja Mock-First (menggantikan bagian 11 dan fase di prompt)

Alat belum final (MPU-6050 dan ADXL345 masih diuji). Karena aplikasi hanya membaca kontrak data, aplikasi dikerjakan **lebih dulu dengan data tiruan (mock)**, lalu disambungkan ke Firebase.

## D1. Repository dengan dua implementasi

- Buat antarmuka `ReadingRepository` (stream `Reading?` dari `/realtime`) dan `HistoryRepository` (daftar `HistoryEntry`).
- **`MockReadingRepository`:** memancarkan data contoh tiap 1 detik dan bisa berganti skenario: AMAN, WASPADA, BAHAYA, Data usang (berhenti memancar), Offline, Menunggu data.
- **`FirebaseReadingRepository`:** membaca stream Firebase sesuai kontrak di bagian 3.
- Pemilihan implementasi lewat satu tempat saja (provider), misalnya `--dart-define=USE_MOCK=true`.
- Di build debug, sediakan panel kecil untuk berpindah skenario mock (tidak tampil di build rilis).
- Logika kondisi, kesegaran data, dan parsing berada di atas repository, sehingga bekerja sama untuk mock maupun Firebase.

## D2. Label sensor dalam satu file

Buat `lib/core/config/sensor_labels.dart` berisi nama sensor yang tampil (kemiringan: MPU-6050, getaran: ADXL345, kelembapan tanah: Soil v1.2). Jika getaran kembali memakai SW-420, cukup ubah satu baris.

## D3. Urutan pengerjaan baru

| Fase | Isi | Butuh alat? |
| --- | --- | --- |
| 0 | Setup proyek, Firebase, penjaga rute | Tidak |
| 1 | Login Google (butuh SHA-1 terdaftar) | Tidak |
| 2 | Model, antarmuka repository, Mock, dashboard dasar (status + 4 kartu) | Tidak |
| 3 | Kondisi koneksi (Menunggu, Offline, Usang, Live) dan kesegaran data | Tidak |
| 4 | Riwayat, Tentang, tema (data mock) | Tidak |
| 5 | Ganti ke `FirebaseReadingRepository`, uji lewat Firebase Console | Tidak (Console cukup) |
| 6 | Tren, kartu detail sensor, latensi | Tidak |
| 7 | Notifikasi lokal | Tidak |
| 8 | Uji dengan alat sungguhan dan poles | Ya |

## D4. Ditunda sampai alat dan model final

Kartu Ambang Batas, badge per sensor, kalimat penjelas hero, tampilan `vibration_delta`, kartu kondisi udara, layar Data Collection, dan notifikasi saat aplikasi tertutup.

## D5. Tambahan untuk prompt di Bagian C

Tempel paragraf ini ke prompt, dan ganti daftar fase di dalamnya dengan tabel D3:

```text
PENTING: alat IoT belum final. Buat antarmuka ReadingRepository dan HistoryRepository dengan DUA implementasi: Mock (data contoh, bisa berganti skenario AMAN/WASPADA/BAHAYA/Data usang/Offline/Menunggu, panel pemilih skenario hanya di build debug) dan Firebase. Mulai dari Mock. Pemilihan implementasi lewat satu provider dan --dart-define=USE_MOCK. Nama sensor yang tampil disimpan di lib/core/config/sensor_labels.dart. Semua logika kondisi, kesegaran data, dan parsing harus berada di atas repository sehingga identik untuk Mock dan Firebase. Tunda kartu Ambang Batas, badge per sensor, vibration_delta, kartu udara, dan Data Collection.
```

## D6. Checklist hari pertama

1. Pasang Flutter, Android Studio (untuk SDK), VS Code beserta ekstensi Flutter dan Dart. Jalankan `flutter doctor` sampai bagian Android bersih.
2. Buat atau clone proyek dengan package `com.aphelion.terra`.
3. Taruh `google-services.json` di `android/app/` dan pasang plugin Google Services di Gradle.
4. Pasang paket dengan `flutter pub add`.
5. Jalankan `signingReport`, kirim SHA-1 ke Jizdan, dan minta berkas `google-services.json` terbaru setelah SHA-1 didaftarkan.
6. Jalankan aplikasi kosong di HP atau emulator ber-Google Play dengan `flutter run` untuk memastikan Firebase terinisialisasi.
7. Baru masuk ke Fase 1 dan 2.
