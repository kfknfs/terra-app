import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../domain/app_user.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';

/// Implementasi autentikasi dengan Google Sign-In dan Firebase Auth.
///
/// Android membaca client OAuth web langsung dari `google-services.json`, jadi
/// `serverClientId` tidak perlu diisi manual selama berkas tersebut memuat
/// entri `client_type: 3`.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, GoogleSignIn? googleSignIn})
    : _auth = auth ?? FirebaseAuth.instance,
      _googleSignIn = googleSignIn ?? GoogleSignIn.instance;

  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;

  /// `initialize` hanya boleh dipanggil sekali untuk seluruh umur aplikasi.
  Future<void>? _inisialisasi;

  Future<void> _pastikanSiap() {
    return _inisialisasi ??= _googleSignIn.initialize();
  }

  @override
  Stream<AppUser?> get authStateChanges =>
      _auth.authStateChanges().map(_dariFirebase);

  @override
  Future<AppUser> signInWithGoogle() async {
    await _pastikanSiap();

    final GoogleSignInAccount akun = await _googleSignIn.authenticate();
    final String? idToken = akun.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw const AuthFailureException(AuthFailure.generic);
    }

    // Firebase hanya membutuhkan ID token untuk membuat sesi Google.
    final AuthCredential kredensial = GoogleAuthProvider.credential(
      idToken: idToken,
    );
    final UserCredential hasil = await _auth.signInWithCredential(kredensial);
    final User? pengguna = hasil.user;
    if (pengguna == null) {
      throw const AuthFailureException(AuthFailure.generic);
    }

    return _dariFirebase(pengguna, fallbackPhotoUrl: akun.photoUrl)!;
  }

  @override
  Future<void> signOut() async {
    await _pastikanSiap();
    await _googleSignIn.signOut();
    await _auth.signOut();
  }

  AppUser? _dariFirebase(User? pengguna, {String? fallbackPhotoUrl}) {
    if (pengguna == null) {
      return null;
    }

    final resolvedPhoto = (pengguna.photoURL?.trim().isNotEmpty ?? false)
        ? pengguna.photoURL!.trim()
        : fallbackPhotoUrl?.trim();

    return AppUser(
      id: pengguna.uid,
      email: pengguna.email ?? '',
      displayName: pengguna.displayName,
      photoUrl: (resolvedPhoto?.isNotEmpty ?? false) ? resolvedPhoto : null,
    );
  }
}
