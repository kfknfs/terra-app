import 'app_user.dart';

/// Kontrak autentikasi TERRA.
///
/// Implementasi Firebase dipakai pada build rilis, sedangkan implementasi mock
/// hanya dapat dipakai pada build debug untuk mengerjakan fase berikutnya tanpa
/// Login Google.
abstract interface class AuthRepository {
  /// Perubahan pengguna yang sedang masuk, termasuk nilai awal saat didengar.
  Stream<AppUser?> get authStateChanges;

  /// Memulai proses masuk dengan Google.
  ///
  /// Melempar [AuthFailureException] atau kesalahan lain jika proses gagal.
  Future<AppUser> signInWithGoogle();

  /// Mengakhiri sesi pengguna saat ini.
  Future<void> signOut();
}
