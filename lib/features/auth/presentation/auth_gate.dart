import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/motion/terra_motion.dart';
import '../../../core/theme/terra_palette.dart';
import '../../shell/presentation/main_shell.dart';
import '../providers/auth_providers.dart';
import 'login_screen.dart';

/// Menentukan layar berdasarkan status sesi pengguna.
///
/// Belum masuk menampilkan layar Login, sedangkan sesi aktif menampilkan
/// kerangka navigasi Dashboard, Riwayat, Asisten, dan Tentang.
class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends ConsumerState<AuthGate> {
  String? _initialStateKey;

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);

    final (String stateKey, Widget child) = authState.when(
      data: (user) {
        if (user == null) {
          return ('login', const LoginScreen());
        }
        return ('shell-${user.id}', MainShell(user: user));
      },
      loading: () => ('loading', const _AuthLoading()),
      error: (_, _) => ('error', const _AuthError()),
    );

    _initialStateKey ??= stateKey;
    final shouldAnimate = stateKey != _initialStateKey;

    return TerraFadeSlideIn(
      key: ValueKey(stateKey),
      animate: shouldAnimate,
      offsetY: 6,
      duration: TerraMotion.medium,
      child: child,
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
