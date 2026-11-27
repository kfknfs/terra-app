# TERRA (Tracking Earth Risk & Real-time Alert)

Aplikasi Android (Flutter) untuk memantau sistem peringatan dini tanah longsor
APHELION: status bahaya, nilai sensor, tren, dan riwayat perubahan status dari
Firebase Realtime Database.

Proyek Praktikum Internet of Things, D3 Teknik Informatika IK-2B, Politeknik
Negeri Semarang. Dosen: Liliek Triyono, S.T., M.Kom.

## Prasyarat

- Flutter SDK (stable) dan Android SDK
- VS Code dengan ekstensi Flutter dan Dart
- HP Android (USB debugging) atau emulator dengan Google Play

## Menyiapkan proyek

1. Clone repositori ini, lalu jalankan: flutter pub get
2. Minta berkas google-services.json ke Jizdan (berkas ini tidak ada di
   repositori), lalu taruh di android/app/google-services.json
3. Untuk Login Google, SHA-1 debug laptopmu harus didaftarkan di Firebase
   Console oleh Jizdan, lalu unduh ulang google-services.json setelahnya.
   Dapatkan SHA-1 dengan: cd android lalu gradlew signingReport

## Menjalankan

- Mode Mock (data contoh, tanpa Firebase): pilih konfigurasi "TERRA (Mock)"
  di VS Code lalu F5, atau: flutter run --dart-define=USE_MOCK=true
- Mode Firebase (data nyata): pilih "TERRA (Firebase)" lalu F5, atau:
  flutter run

Build rilis selalu memakai mode Firebase.

## Pemeriksaan kode

    flutter analyze
    flutter test

## Dokumentasi

- docs/tech-spec.md : spesifikasi teknis, panduan setup, dan prompt agent
- docs/rtdb_seed.json : struktur data Firebase
- docs/design/ : ekspor desain Figma

## Aturan penting

- Aplikasi hanya menampilkan status dari field status di Firebase. Aplikasi
  tidak menghitung status.
- Jangan commit google-services.json, token database, atau kunci apa pun.

## Tim Aphelion

Anisa Aulia, Haqqi Raya Syachputra, Jizdan Yuflikh Rachmat (ketua),
Kafka Nafisa, Nazriel Farras K. P. S, Raffael Deannova I. F