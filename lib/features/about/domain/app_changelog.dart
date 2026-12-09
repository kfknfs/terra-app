import 'package:flutter/foundation.dart';

/// Identitas versi dan build aplikasi TERRA yang terpasang saat ini.
abstract final class AppVersionMeta {
  static const String versionName = '1.3.0';
  static const int buildNumber = 5;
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
