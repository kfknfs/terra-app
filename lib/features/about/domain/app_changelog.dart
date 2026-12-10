import 'package:flutter/foundation.dart';

/// Identitas versi dan build aplikasi TERRA yang terpasang saat ini.
abstract final class AppVersionMeta {
  static const String versionName = '1.7.4';
  static const int buildNumber = 13;
  static const String displayVersion = 'v$versionName';
}

/// Catatan satu rilis TERRA untuk bagian Changelog pada halaman Tentang.
@immutable
class ChangelogRelease {
  const ChangelogRelease({
    required this.version,
    required this.buildNumber,
    required this.dateLabel,
    required this.title,
    required this.changes,
  });

  final String version;
  final int buildNumber;
  final String dateLabel;
  final String title;
  final List<String> changes;
}

const List<ChangelogRelease> terraChangelogReleases = [
  ChangelogRelease(
    version: 'v1.7.4',
    buildNumber: 13,
    dateLabel: '11 Des 2026',
    title: 'Asisten AI Geo Kontekstual, Kenal Akun & Tim Aphelion',
    changes: [
      'Menghapus blokir kata kunci lokal saat Gemini AI aktif sehingga pertanyaan lanjutan (follow-up) dan percakapan natural langsung diproses penuh oleh Gemini.',
      'Menyuntikkan identitas akun aktif yang sedang login serta profil lengkap 6 anggota Kelompok Aphelion IK-2B Polines, dosen pengampu, dan referensi jurnal ke konteks Geo.',
      'Mencegah Geo menyelipkan peringatan DATA USANG atau laporan sensor secara tidak relevan saat pengguna menanyakan akun, tim pengembang, atau panduan fitur.',
    ],
  ),
  ChangelogRelease(
    version: 'v1.7.3',
    buildNumber: 12,
    dateLabel: '11 Des 2026',
    title: 'Asisten AI Geo Gemini 3.5 Flash-Lite & Anotasi Multi-Langkah',
    changes: [
      'Aktivasi Gemini 3.5 Flash-Lite pada Asisten AI Geo untuk analisis sensor real-time, kebencanaan, dan tanya-jawab IoT yang lebih luas.',
      'Perluasan filter topik Geo dan dukungan anotasi coretan layar multi-langkah berurutan sesuai permintaan chat.',
    ],
  ),
  ChangelogRelease(
    version: 'v1.7.2',
    buildNumber: 11,
    dateLabel: '11 Des 2026',
    title: 'Pembersihan Fitur Peta Lokasi & Penyederhanaan Beranda',
    changes: [
      'Menghapus permanen kartu Peta Lokasi dan kode GPS dari Beranda serta Pengaturan karena hardware ESP32 tidak menggunakan modul GPS.',
      'Menyederhanakan izin lokasi Android kembali ke akses lokasi perkiraan untuk prakiraan hujan Geo.',
    ],
  ),
  ChangelogRelease(
    version: 'v1.7.1',
    buildNumber: 10,
    dateLabel: '11 Des 2026',
    title: 'Toggle Peta Lokasi di Beranda & Sinkronisasi OTA Build 10',
    changes: [
      'Menambahkan toggle Tampil/Sembunyi untuk kartu Peta Lokasi di Beranda pada tab Tentang -> Pengaturan dengan penyimpanan persisten.',
      'Kenaikan buildNumber ke 10 agar perangkat di v1.7.0 (Build 9) dan versi sebelumnya menerima pembaruan OTA otomatis.',
    ],
  ),
  ChangelogRelease(
    version: 'v1.7.0',
    buildNumber: 9,
    dateLabel: '10 Des 2026',
    title: 'Pop-Up WASPADA Luar Aplikasi & Peta Lokasi GPS Real-Time',
    changes: [
      'Pop-up layar penuh luar aplikasi (di atas aplikasi lain & layar kunci) kini mendukung status WASPADA (amber) selain BAHAYA, lengkap dengan eskalasi mulus dan tombol uji 5 detik.',
      'Kartu Lokasi Rangkaian di Beranda dengan pembacaan GPS real-time ESP32 (gps_lat, gps_lng, satelit), posisi GPS pengguna, serta jarak dan arah mata angin.',
      'Modal peta interaktif OpenStreetMap (geser, zoom, fokus Node-01 & Posisi Saya) dan pintasan navigasi langsung ke Google Maps.',
    ],
  ),
  ChangelogRelease(
    version: 'v1.6.0',
    buildNumber: 8,
    dateLabel: '10 Des 2026',
    title: 'Beranda 2-Kolom + DHT22, Tentang 3-Tab & Alarm Layar Penuh Native',
    changes: [
      'Activity darurat layar penuh native TerraEmergencyActivity + overlay full-screen dengan sirene tunggal dan getar kontinu.',
      'Deteksi otomatis izin Xiaomi/MIUI (Mulai Otomatis, Pop-Up Latar, Layar Kunci) dengan centang per-izin dan auto-hide kartu.',
      'Simulasi Tes Pop-Up Latar (5 dtk) berbasis AlarmManager yang tetap berjalan saat aplikasi ditutup dari Recent Apps.',
      'Revisi Beranda klinometer 2-kolom dengan kartu udara DHT22 terpadu, label Kadar Air, serta halaman Tentang 3 sub-tab ringkas.',
    ],
  ),
  ChangelogRelease(
    version: 'v1.5.0',
    buildNumber: 7,
    dateLabel: '10 Des 2026',
    title: 'Maskot Geo Melayang Hidup, Anotasi Coretan & Prakiraan Hujan',
    changes: [
      'Maskot AI Geo melayang tanpa bingkai dengan 4 animasi WebP transparan reaktif status lereng dan koreografi chat 4-beat.',
      'Panduan anotasi coretan tangan interaktif (kotak, lingkaran, panah) untuk menyorot fitur Beranda, Riwayat, dan Tentang.',
      'Integrasi prakiraan hujan real-time Open-Meteo berbasis lokasi perkiraan pengguna langsung di Asisten Geo.',
    ],
  ),
  ChangelogRelease(
    version: 'v1.4.0',
    buildNumber: 6,
    dateLabel: '9 Des 2026',
    title: 'Tema Hybrid, Klinometer Penampang Tanah & Suara Peringatan',
    changes: [
      'Tema Hybrid Navy/Slate & Biru dengan klinometer penampang tanah dan panduan izin pop-up overlay latar.',
      'Channel suara notifikasi terpisah WASPADA dan BAHAYA dengan toggle Suara Peringatan in-app.',
      'Pemulihan visual desain awal Login, Riwayat, Asisten AI, dan pembaruan peran tim pengembang.',
    ],
  ),
  ChangelogRelease(
    version: 'v1.3.0',
    buildNumber: 5,
    dateLabel: '9 Des 2026',
    title: 'Instrumen Lapangan Carbon Obsidian & Warm Field Paper',
    changes: [
      'Tema baru Carbon Obsidian (gelap) & Warm Field Paper (terang) dengan kontras WCAG AA penuh.',
      'Font instrumen lokal IBM Plex Sans + JetBrains Mono (tabular-nums) tanpa dependensi tambahan.',
      'Live Cross-Section Slope Clinometer pada Hero Dashboard dengan batas BAHAYA dinamis 14°/16°.',
      'Matriks telemetri hairline 2x2 menyatu + grafik seismograf 5 menit berskala terpisah (0-40°).',
      'Penyederhanaan layar Login, Splash topografi 450 ms, Riwayat stratigrafis, konsol Geo, dan Dossier Tentang.',
    ],
  ),
  ChangelogRelease(
    version: 'v1.2.0',
    buildNumber: 4,
    dateLabel: '9 Des 2026',
    title: 'Rilis AOT Ringan, Branded Splash, Ekspor CSV & Kalibrasi ML',
    changes: [
      'Startup non-blocking paralel + build release AOT R8 agar jauh lebih ringan dibuka.',
      'Animated Branded Splash screen TERRA (1,8 dtk) selaras dengan Android 12+ splash.',
      'Lazy-mount tab di MainShell agar Dashboard langsung aktif tanpa beban tab lain.',
      'Ekspor laporan riwayat ke CSV (FileProvider share sheet & papan klip).',
      'Skeleton shimmer pemuatan Riwayat/koneksi serta kartu Ambang Kalibrasi ML ESP32.',
    ],
  ),
  ChangelogRelease(
    version: 'v1.1.1',
    buildNumber: 3,
    dateLabel: '8 Des 2026',
    title: 'Hardening Produksi, Motion 60/120fps & Draf AI',
    changes: [
      'Splash Android 12+ serasi tema dan skala teks adaptif layar sempit 360dp.',
      'Animasi transisi halus tanpa Opacity saveLayer, TickerMode tab aktif, dan cache decode aset.',
      'Pemulihan draf pesan Asisten AI (TTL 24 jam) serta perataan kartu Geo.',
      'Toggle pemantauan latar anti-race, anti-double-tap keluar, dan target sentuh >= 44dp.',
      'Sanitasi pesan error pembaruan & startup agar ramah pengguna.',
    ],
  ),
  ChangelogRelease(
    version: 'v1.1.0',
    buildNumber: 2,
    dateLabel: '8 Des 2026',
    title: 'Audit Beranda, Maskot Geo & Auto-Updater',
    changes: [
      'Maskot AI Geo di tab Asisten dengan 4 ekspresi reaktif status lereng.',
      'Foto profil Google di header seluruh tab dan kartu profil Tentang.',
      'Auto In-App Updater via Firebase RTDB dengan unduh & pasang APK langsung.',
      'Logo TERRA pada ikon launcher Android adaptif dan splash screen.',
      'Audit ikon Beranda serta motion transitions pada navigasi, Hero, dan chat.',
    ],
  ),
  ChangelogRelease(
    version: 'v1.0.0',
    buildNumber: 1,
    dateLabel: '8 Des 2026',
    title: 'Rilis Produksi Awal Kalibrasi Akuarium ML',
    changes: [
      'Sinkronisasi payload 2 Hz ESP32 (tilt 3D, median 2 dtk, zona tanah K-Means).',
      'Pemantauan latar belakang Android + pop-up alarm darurat BAHAYA.',
      'Asisten AI TERRA (Gemini API + fallback lokal offline) dan tab Riwayat.',
      'Tema Gelap dan Terang lengkap mengikuti spesifikasi Figma.',
    ],
  ),
];
