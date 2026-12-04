import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../core/config/sensor_labels.dart';
import '../../../core/theme/terra_palette.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/reading.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/providers/auth_providers.dart';
import '../providers/dashboard_providers.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/mock_scenario_bar.dart';
import 'widgets/sensor_metric_grid.dart';
import 'widgets/status_hero_card.dart';
import 'widgets/status_meaning_card.dart';

/// Layar Dashboard dasar TERRA (Fase 2).
///
/// Menampilkan status bahaya dari stream `/realtime`, 4 kartu sensor utama,
/// referensi arti status, waktu pembaruan terakhir, serta panel skenario mock
/// khusus pada build debug mode mock.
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

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: palette.background,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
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
                    if (_tampilkanPanelMock) ...[
                      const MockScenarioBar(),
                      const SizedBox(height: 14),
                    ],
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
                    _UpdateMetaCard(reading: reading),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _bukaMenuAkun(BuildContext context, WidgetRef ref) async {
    final palette = TerraPalette.of(context);
    final isMock = AppConfig.useMock;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: palette.accent.withValues(alpha: 0.16),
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
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.of(sheetContext).pop();
                      await ref.read(authRepositoryProvider).signOut();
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
        );
      },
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
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark
            ? Color.alphaBlend(
                palette.danger.withValues(alpha: 0.12),
                palette.surface,
              )
            : Color.alphaBlend(
                palette.danger.withValues(alpha: 0.07),
                palette.surface,
              ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.danger.withValues(alpha: 0.35)),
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
                  borderRadius: BorderRadius.circular(10),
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

class _UpdateMetaCard extends StatelessWidget {
  const _UpdateMetaCard({required this.reading});

  final Reading? reading;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final jamUpdate = formatJamMenitDetik(reading?.timestampMs);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Update terakhir',
                  style: TextStyle(
                    color: palette.textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  jamUpdate,
                  style: TextStyle(
                    color: palette.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  'Sensor aktif',
                  style: TextStyle(
                    color: palette.textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  SensorLabels.ringkasanSensor,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 12.5,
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

String _pesanErrorStream(Object error) {
  if (error is FirebaseException && error.code == 'permission-denied') {
    return 'Akses ke data ditolak. Pastikan akun sudah masuk dan aturan Firebase mengizinkan baca.';
  }
  if (error.toString().toLowerCase().contains('permission-denied')) {
    return 'Akses ke data ditolak. Pastikan akun sudah masuk dan aturan Firebase mengizinkan baca.';
  }
  return 'Gagal memuat data sensor. Periksa koneksi internet lalu coba lagi.';
}
