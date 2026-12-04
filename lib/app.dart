import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'core/theme/terra_palette.dart';
import 'core/theme/theme_mode_provider.dart';
import 'features/auth/presentation/auth_gate.dart';

class TerraApp extends ConsumerWidget {
  const TerraApp({super.key, this.startupError});

  /// Kesalahan inisialisasi Firebase, jika ada.
  final Object? startupError;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final startupError = this.startupError;
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: 'TERRA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      home: startupError == null
          ? const AuthGate()
          : _StartupErrorScreen(error: startupError),
    );
  }
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen({required this.error});

  final Object error;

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
                  'Firebase gagal disiapkan',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Periksa google-services.json dan konfigurasi Android, lalu '
                  'jalankan ulang aplikasi.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  error.toString(),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: palette.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
