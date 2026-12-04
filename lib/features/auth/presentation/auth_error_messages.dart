import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../domain/auth_failure.dart';

/// Mengubah kesalahan autentikasi menjadi pesan yang aman ditampilkan.
///
/// Pesan tidak pernah memuat stack trace, kode internal, atau detail teknis
/// lain agar pengguna hanya menerima penjelasan yang dapat ditindaklanjuti.
String pesanKegagalanAuth(Object error) {
  if (error is AuthFailureException) {
    return error.failure.message;
  }

  if (error is GoogleSignInException) {
    switch (error.code) {
      case GoogleSignInExceptionCode.canceled:
        return AuthFailure.canceled.message;
      case GoogleSignInExceptionCode.clientConfigurationError:
      case GoogleSignInExceptionCode.providerConfigurationError:
        return AuthFailure.developerConfiguration.message;
      case GoogleSignInExceptionCode.unknownError:
        if (_menyiratkanMasalahKonfigurasi(error.description)) {
          return AuthFailure.developerConfiguration.message;
        }
        return AuthFailure.generic.message;
      default:
        return AuthFailure.generic.message;
    }
  }

  if (error is FirebaseAuthException) {
    switch (error.code) {
      case 'network-request-failed':
        return AuthFailure.noInternet.message;
      case 'web-context-canceled':
      case 'cancelled':
        return AuthFailure.canceled.message;
      case 'operation-not-allowed':
      case 'invalid-api-key':
      case 'app-not-authorized':
      case 'unauthorized-domain':
        return AuthFailure.developerConfiguration.message;
      default:
        return AuthFailure.generic.message;
    }
  }

  return AuthFailure.generic.message;
}

/// Beberapa perangkat mengembalikan DEVELOPER_ERROR sebagai `unknownError`.
/// Deskripsi hanya dipakai untuk klasifikasi, tidak pernah ditampilkan.
bool _menyiratkanMasalahKonfigurasi(String? deskripsi) {
  if (deskripsi == null) {
    return false;
  }

  final teks = deskripsi.toLowerCase();
  return teks.contains('developer_error') ||
      teks.contains('api exception: 10') ||
      teks.contains('sha-1') ||
      teks.contains('serverclientid');
}
