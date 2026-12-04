import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:terra/features/auth/domain/auth_failure.dart';
import 'package:terra/features/auth/presentation/auth_error_messages.dart';

/// Firebase menandai konstruktor [FirebaseAuthException] sebagai protected,
/// sehingga pengujian memakai subclass seperti yang disarankan analyzer.
class _UjiFirebaseAuthException extends FirebaseAuthException {
  _UjiFirebaseAuthException(String code) : super(code: code);
}

void main() {
  group('pesanKegagalanAuth', () {
    test('pengguna membatalkan login', () {
      final pesan = pesanKegagalanAuth(
        const GoogleSignInException(code: GoogleSignInExceptionCode.canceled),
      );

      expect(pesan, AuthFailure.canceled.message);
    });

    test('tidak ada koneksi internet dari Firebase', () {
      final pesan = pesanKegagalanAuth(
        _UjiFirebaseAuthException('network-request-failed'),
      );

      expect(pesan, AuthFailure.noInternet.message);
    });

    test('konfigurasi client Google salah menyebut SHA-1', () {
      final pesan = pesanKegagalanAuth(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.clientConfigurationError,
        ),
      );

      expect(pesan, AuthFailure.developerConfiguration.message);
      expect(pesan, contains('SHA-1'));
    });

    test('konfigurasi provider Google salah memakai pesan developer', () {
      final pesan = pesanKegagalanAuth(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.providerConfigurationError,
        ),
      );

      expect(pesan, AuthFailure.developerConfiguration.message);
    });

    test('DEVELOPER_ERROR pada unknownError tetap dikenali sebagai SHA-1', () {
      final pesan = pesanKegagalanAuth(
        const GoogleSignInException(
          code: GoogleSignInExceptionCode.unknownError,
          description: 'ApiException: 10: DEVELOPER_ERROR',
        ),
      );

      expect(pesan, AuthFailure.developerConfiguration.message);
    });

    test('Firebase operation-not-allowed dianggap salah konfigurasi', () {
      final pesan = pesanKegagalanAuth(
        _UjiFirebaseAuthException('operation-not-allowed'),
      );

      expect(pesan, AuthFailure.developerConfiguration.message);
    });

    test('kesalahan tak dikenal memakai pesan umum tanpa detail teknis', () {
      final pesan = pesanKegagalanAuth(
        Exception('stack trace internal dan token rahasia'),
      );

      expect(pesan, AuthFailure.generic.message);
      expect(pesan, isNot(contains('stack trace')));
      expect(pesan, isNot(contains('rahasia')));
    });

    test('AuthFailureException diteruskan sesuai jenisnya', () {
      final pesan = pesanKegagalanAuth(
        const AuthFailureException(AuthFailure.noInternet),
      );

      expect(pesan, AuthFailure.noInternet.message);
    });
  });
}
