import 'dart:async';

import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

/// Implementasi autentikasi palsu untuk pengembangan tanpa Firebase.
///
/// Implementasi ini tidak mengimpor atau memanggil Firebase sama sekali.
class MockAuthRepository implements AuthRepository {
  MockAuthRepository({
    AppUser? initialUser,
    this.signInDelay = const Duration(milliseconds: 350),
  }) : _penggunaSaatIni = initialUser;

  /// Jeda buatan agar indikator loading pada tombol tetap terlihat wajar.
  final Duration signInDelay;

  static const AppUser mockUser = AppUser(
    id: 'mock-kafka',
    email: 'kafka.mock@terra.local',
    displayName: 'Kafka (mock)',
  );

  final StreamController<AppUser?> _perubahan =
      StreamController<AppUser?>.broadcast();
  AppUser? _penggunaSaatIni;

  @override
  Stream<AppUser?> get authStateChanges async* {
    yield _penggunaSaatIni;
    yield* _perubahan.stream;
  }

  @override
  Future<AppUser> signInWithGoogle() async {
    if (signInDelay > Duration.zero) {
      await Future<void>.delayed(signInDelay);
    }
    _penggunaSaatIni = mockUser;
    _perubahan.add(_penggunaSaatIni);
    return mockUser;
  }

  @override
  Future<void> signOut() async {
    _penggunaSaatIni = null;
    _perubahan.add(null);
  }

  /// Menutup aliran internal, dipakai oleh pengujian.
  Future<void> dispose() => _perubahan.close();
}
