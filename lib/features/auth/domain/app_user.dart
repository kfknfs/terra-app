import 'package:flutter/foundation.dart';

/// Data pengguna yang sedang masuk ke aplikasi.
///
/// Model ini sengaja tidak bergantung pada Firebase agar layar dan pengujian
/// dapat memakai pengguna palsu saat mode mock aktif.
@immutable
class AppUser {
  const AppUser({required this.id, required this.email, this.displayName});

  /// ID unik pengguna dari penyedia autentikasi.
  final String id;

  /// Alamat email pengguna. Bisa kosong jika penyedia tidak memberikannya.
  final String email;

  /// Nama tampilan opsional dari penyedia autentikasi.
  final String? displayName;

  /// Nama yang aman ditampilkan, dengan email sebagai cadangan.
  String get namaTampilan {
    final nama = displayName?.trim();
    if (nama != null && nama.isNotEmpty) {
      return nama;
    }
    if (email.isNotEmpty) {
      return email;
    }
    return 'Pengguna TERRA';
  }
}
