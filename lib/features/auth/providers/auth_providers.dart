import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../data/firebase_auth_repository.dart';
import '../data/mock_auth_repository.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

/// Satu-satunya tempat pemilihan implementasi autentikasi.
///
/// [AppConfig.useMock] sudah memaksa Firebase pada build rilis, sehingga mock
/// tidak mungkin aktif di APK rilis.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (AppConfig.useMock) {
    return MockAuthRepository();
  }

  return FirebaseAuthRepository();
});

/// Status pengguna yang sedang masuk, berasal dari repository terpilih.
final authStateProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});
