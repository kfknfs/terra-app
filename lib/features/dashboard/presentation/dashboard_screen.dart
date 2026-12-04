import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/sensor_labels.dart';
import '../../../core/theme/terra_palette.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/node_status.dart';
import '../../../data/models/reading.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/providers/auth_providers.dart';
import '../providers/dashboard_providers.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/mock_scenario_bar.dart';
import 'widgets/sensor_metric_grid.dart';
import 'widgets/status_hero_card.dart';
import 'widgets/status_meaning_card.dart';

/// Layar Dashboard dasar TERRA (Fase 2) sesuai frame Figma.
///
/// Menampilkan ambient tint status di bagian atas, Header, Hero Keterangan
/// Bahaya, grid 2x2 sensor (Roll & Pitch dengan dial kemiringan langsung),
/// kartu Arti Status, kartu info pembaruan terakhir, serta panel skenario mock
/// di bagian bawah khusus build debug mode mock.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({
    super.key,
    required this.user,
    this.showMockPanelOverride,
  });

  final AppUser user;

  /// Override visibilitas panel skenario mock untuk pengujian widget.
  final bool? showMockPanelOverride;

  bool get _tampilkanPanelMock =>
      showMockPanelOverride ?? (AppConfig.useMock && kDebugMode);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;
    final readingAsync = ref.watch(readingProvider);

    final badge = readingAsync.when(
      data: (reading) => reading?.status != null
          ? HeaderStreamBadge.live
          : HeaderStreamBadge.menunggu,
      loading: () => HeaderStreamBadge.menunggu,
      error: (_, _) => HeaderStreamBadge.error,
    );

    final reading = readingAsync.asData?.value;
    final topWash = _ambientTopColor(
      status: reading?.status,
      hasError: readingAsync.hasError,
      isDark: isDark,
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: palette.background,
        body: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: const Alignment(0, -0.18),
              colors: [topWash, palette.background],
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DashboardHeader(
                        user: user,
                        badge: badge,
                        onAvatarTap: () => _bukaMenuAkun(context, ref),
                      ),
                      const SizedBox(height: 16),
                      if (readingAsync.hasError) ...[
                        _StreamErrorCard(
                          message: _pesanErrorStream(readingAsync.error!),
                          onRetry: () => ref.invalidate(readingProvider),
                        ),
                        const SizedBox(height: 14),
                      ] else ...[
                        StatusHeroCard(
                          reading: reading,
                          isMockMode: AppConfig.useMock,
                        ),
                        const SizedBox(height: 14),
                      ],
                      SensorMetricGrid(reading: reading),
                      const SizedBox(height: 14),
                      StatusMeaningCard(activeStatus: reading?.status),
                      const SizedBox(height: 14),
                      _UpdateMetaRow(
                        reading: reading,
                        isLive: badge == HeaderStreamBadge.live,
                      ),
                      if (_tampilkanPanelMock) ...[
                        const SizedBox(height: 14),
                        const MockScenarioBar(),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _bukaMenuAkun(BuildContext context, WidgetRef ref) async {
    final isMock = AppConfig.useMock;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Consumer(
          builder: (context, sheetRef, _) {
            final palette = TerraPalette.of(context);
            final currentTheme = sheetRef.watch(themeModeProvider);

            return Container(
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(22),
                ),
                border: Border(top: BorderSide(color: palette.line)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: palette.line,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: palette.accent.withValues(
                              alpha: 0.16,
                            ),
                            child: Text(
                              inisialPengguna(user.namaTampilan),
                              style: TextStyle(
                                color: palette.accent,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.namaTampilan,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: palette.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (user.email.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    user.email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: palette.textMuted,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: palette.surfaceAlt,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: palette.line),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isMock
                                  ? Icons.science_outlined
                                  : Icons.cloud_done_outlined,
                              size: 16,
                              color: palette.accent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isMock
                                    ? 'Sumber data: Mode Mock'
                                    : 'Sumber data: Firebase RTDB',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: palette.textSecondary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'Tampilan',
                        style: TextStyle(
                          color: palette.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _ThemeOptionButton(
                            label: 'Terang',
                            icon: Icons.wb_sunny_outlined,
                            selected: currentTheme == ThemeMode.light,
                            onTap: () => sheetRef
                                .read(themeModeProvider.notifier)
                                .setMode(ThemeMode.light),
                          ),
                          const SizedBox(width: 8),
                          _ThemeOptionButton(
                            label: 'Gelap',
                            icon: Icons.dark_mode_outlined,
                            selected: currentTheme == ThemeMode.dark,
                            onTap: () => sheetRef
                                .read(themeModeProvider.notifier)
                                .setMode(ThemeMode.dark),
                          ),
                          const SizedBox(width: 8),
                          _ThemeOptionButton(
                            label: 'Sistem',
                            icon: Icons.settings_brightness_outlined,
                            selected: currentTheme == ThemeMode.system,
                            onTap: () => sheetRef
                                .read(themeModeProvider.notifier)
                                .setMode(ThemeMode.system),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            Navigator.of(sheetContext).pop();
                            await sheetRef
                                .read(authRepositoryProvider)
                                .signOut();
                          },
                          style: OutlinedButton.styleFrom(
                            foregroundColor: palette.dangerText,
                            side: BorderSide(
                              color: palette.danger.withValues(alpha: 0.45),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.logout_rounded, size: 18),
                          label: const Text(
                            'Keluar',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _ThemeOptionButton extends StatelessWidget {
  const _ThemeOptionButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;

    return Expanded(
      child: Material(
        color: selected
            ? palette.accent.withValues(alpha: isDark ? 0.22 : 0.14)
            : palette.surfaceAlt,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: selected ? palette.accent : palette.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: selected ? palette.accent : palette.textSecondary,
                ),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? palette.accent : palette.textSecondary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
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

class _StreamErrorCard extends StatelessWidget {
  const _StreamErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: isDark
            ? Color.alphaBlend(
                palette.danger.withValues(alpha: 0.14),
                palette.surface,
              )
            : Color.alphaBlend(
                palette.danger.withValues(alpha: 0.08),
                palette.surface,
              ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: palette.danger.withValues(alpha: 0.38)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.cloud_off_rounded,
                size: 22,
                color: palette.dangerText,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Gagal Memuat Data Sensor',
                  style: TextStyle(
                    color: palette.dangerText,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: TextStyle(
              color: palette.textSecondary,
              fontSize: 13.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            child: OutlinedButton.icon(
              onPressed: onRetry,
              style: OutlinedButton.styleFrom(
                foregroundColor: palette.dangerText,
                side: BorderSide(color: palette.danger.withValues(alpha: 0.45)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text(
                'Coba lagi',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dua kartu informasi bawah berdampingan mengikuti layout bawah frame Figma.
class _UpdateMetaRow extends StatelessWidget {
  const _UpdateMetaRow({required this.reading, required this.isLive});

  final Reading? reading;
  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final jamUpdate = formatJamMenitDetik(reading?.timestampMs);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _MetaInfoCard(
            icon: Icons.sensors_rounded,
            label: 'Sensor aktif',
            value: SensorLabels.kemiringan,
            footnote: SensorLabels.kelembapanTanah,
            footnoteColor: palette.textMuted,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetaInfoCard(
            icon: Icons.schedule_rounded,
            label: 'Update terakhir',
            value: jamUpdate,
            footnote: isLive ? 'Stream aktif' : 'Menunggu pembacaan',
            footnoteColor: isLive ? palette.safeText : palette.textMuted,
          ),
        ),
      ],
    );
  }
}

class _MetaInfoCard extends StatelessWidget {
  const _MetaInfoCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.footnote,
    required this.footnoteColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final String footnote;
  final Color footnoteColor;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.line),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: palette.accent.withValues(alpha: isDark ? 0.16 : 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 18, color: palette.accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: TextStyle(
                      color: palette.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  footnote,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: footnoteColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Color _ambientTopColor({
  required NodeStatus? status,
  required bool hasError,
  required bool isDark,
}) {
  if (hasError) {
    return isDark ? const Color(0xFF432434) : const Color(0xFFEDD4DE);
  }
  return switch (status) {
    NodeStatus.aman =>
      isDark ? const Color(0xFF123C39) : const Color(0xFFCCE5E3),
    NodeStatus.waspada =>
      isDark ? const Color(0xFF43371C) : const Color(0xFFECE1D4),
    NodeStatus.bahaya =>
      isDark ? const Color(0xFF432434) : const Color(0xFFEDD4DE),
    null => isDark ? const Color(0xFF1D3150) : const Color(0xFFD1DEF6),
  };
}

String _pesanErrorStream(Object error) {
  if (error is FirebaseException && error.code == 'permission-denied') {
    return 'Akses ke data ditolak. Pastikan akun sudah masuk dan aturan Firebase mengizinkan baca.';
  }
  if (error.toString().toLowerCase().contains('permission-denied')) {
    return 'Akses ke data ditolak. Pastikan akun sudah masuk dan aturan Firebase mengizinkan baca.';
  }
  return 'Gagal memuat data sensor. Periksa koneksi internet lalu coba lagi.';
}
