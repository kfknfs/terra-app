import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/terra_palette.dart';
import '../../shell/presentation/main_shell.dart';
import '../providers/auth_providers.dart';
import 'login_screen.dart';

/// Menentukan layar berdasarkan status sesi pengguna.
///
/// Belum masuk menampilkan layar Login, sedangkan sesi aktif menampilkan
/// kerangka navigasi Dashboard, Riwayat, dan Tentang.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);

    return authState.when(
      data: (user) {
        if (user == null) {
          return const LoginScreen();
        }
        return MainShell(user: user);
      },
      loading: () => const _AuthLoading(),
      error: (_, _) => const _AuthError(),
    );
  }
}

class _AuthLoading extends StatelessWidget {
  const _AuthLoading();

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: palette.accent),
              const SizedBox(height: 16),
              Text(
                'Memeriksa sesi...',
                style: TextStyle(color: palette.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuthError extends StatelessWidget {
  const _AuthError();

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 44,
                  color: palette.danger,
                ),
                const SizedBox(height: 16),
                Text(
                  'Gagal memeriksa sesi',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Periksa koneksi internet lalu jalankan ulang aplikasi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
