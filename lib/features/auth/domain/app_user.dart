import 'package:flutter/foundation.dart';

/// Data pengguna yang sedang masuk ke aplikasi.
///
/// Model ini sengaja tidak bergantung pada Firebase agar layar dan pengujian
/// dapat memakai pengguna palsu saat mode mock aktif.
@immutable
class AppUser {
  const AppUser({
    required this.id,
    required this.email,
    this.displayName,
    this.photoUrl,
  });

  /// ID unik pengguna dari penyedia autentikasi.
  final String id;

  /// Alamat email pengguna. Bisa kosong jika penyedia tidak memberikannya.
  final String email;

  /// Nama tampilan opsional dari penyedia autentikasi.
  final String? displayName;

  /// URL foto profil opsional dari akun Google/Firebase.
  final String? photoUrl;

  /// Apakah pengguna memiliki URL foto profil HTTP(S) yang valid.
  bool get hasPhotoUrl {
    final trimmed = photoUrl?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return false;
    }
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        uri.hasAuthority &&
        (uri.scheme == 'https' || uri.scheme == 'http');
  }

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
