import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/bootstrap/app_bootstrap.dart';
import 'core/bootstrap/terra_splash_gate.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/terra_palette.dart';
import 'core/theme/theme_mode_provider.dart';
import 'features/auth/presentation/auth_gate.dart';

/// Membatasi skala teks sistem secara adaptif agar layar sempit tetap nyaman dibaca.
TextScaler clampTerraTextScaler(MediaQueryData media) {
  final maxScale = media.size.width < 388 ? 1.12 : 1.20;
  return media.textScaler.clamp(
    minScaleFactor: 0.90,
    maxScaleFactor: maxScale,
  );
}

class TerraApp extends ConsumerWidget {
  const TerraApp({
    super.key,
    this.startupError,
    this.bootstrapTask,
    this.splashMinDuration = const Duration(milliseconds: 1800),
  });

  /// Kesalahan inisialisasi Firebase, jika ada.
  final Object? startupError;

  /// Tugas inisialisasi non-blocking yang dijalankan sambil menampilkan splash.
  final AppBootstrapTask? bootstrapTask;

  /// Durasi minimum layar splash bermerk sebelum masuk ke `AuthGate`.
  final Duration splashMinDuration;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final startupError = this.startupError;
    final themeMode = ref.watch(themeModeProvider);
    final task = bootstrapTask;

    return MaterialApp(
      title: 'TERRA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(textScaler: clampTerraTextScaler(media)),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: task != null
          ? TerraSplashGate(
              bootstrapTask: task,
              minDuration: splashMinDuration,
              childBuilder: (bootstrapError) => bootstrapError == null
                  ? const AuthGate()
                  : const _StartupErrorScreen(),
            )
          : (startupError == null
                ? const AuthGate()
                : const _StartupErrorScreen()),
    );
  }
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen();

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
                Icon(Icons.cloud_off_rounded, size: 48, color: palette.danger),
                const SizedBox(height: 16),
                Text(
                  'Layanan aplikasi belum siap',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Periksa konfigurasi Firebase dan layanan Google Play, '
                  'lalu buka ulang TERRA.',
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
