/// Jenis kegagalan autentikasi yang perlu ditampilkan ke pengguna.
enum AuthFailure {
  /// Pengguna menutup atau membatalkan pemilihan akun Google.
  canceled('Masuk dengan Google dibatalkan.'),

  /// Perangkat tidak dapat menjangkau layanan Firebase.
  noInternet('Tidak ada koneksi internet. Periksa jaringan lalu coba lagi.'),

  /// Konfigurasi OAuth belum benar, misalnya SHA-1 belum terdaftar.
  developerConfiguration(
    'Google Sign-In belum dikonfigurasi dengan benar. Pastikan SHA-1 '
    'aplikasi sudah terdaftar di Firebase.',
  ),

  /// Kegagalan lain yang tidak dapat dipetakan secara spesifik.
  generic('Gagal masuk dengan Google. Coba lagi beberapa saat lagi.');

  const AuthFailure(this.message);

  /// Pesan siap tampil dalam Bahasa Indonesia.
  final String message;
}

/// Kesalahan autentikasi yang sudah diklasifikasikan.
class AuthFailureException implements Exception {
  const AuthFailureException(this.failure);

  final AuthFailure failure;

  @override
  String toString() => 'AuthFailureException(${failure.name})';
}
