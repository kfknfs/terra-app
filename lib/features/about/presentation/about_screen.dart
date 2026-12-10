import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/sensor_labels.dart';
import '../../../core/config/threshold_config.dart';
import '../../../core/motion/terra_motion.dart';
import '../../../core/theme/terra_palette.dart';
import '../../../core/theme/terra_typography.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/terra_user_avatar.dart';
import '../../ai_agent/providers/ai_agent_providers.dart';
import '../../ai_agent/domain/geo_actions.dart';
import '../../ai_agent/providers/geo_companion_providers.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/providers/auth_providers.dart';
import '../../dashboard/providers/location_providers.dart';
import '../../notifications/domain/background_monitor_gateway.dart';
import '../../notifications/presentation/background_readiness_widgets.dart';
import '../../notifications/providers/notification_providers.dart';
import '../../notifications/providers/warning_sound_provider.dart';
import '../../updater/presentation/app_update_dialog.dart';
import '../../updater/providers/app_update_providers.dart';
import '../domain/app_changelog.dart';

/// Indeks sub-tab aktif pada halaman Tentang:
/// 0 = Pengaturan, 1 = Alarm & Izin, 2 = Informasi.
/// Disimpan lewat Riverpod agar panduan Geo otomatis membuka sub-tab target.
final aboutTabProvider = NotifierProvider<AboutTabNotifier, int>(
  AboutTabNotifier.new,
);

class AboutTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) {
    final clamped = index.clamp(0, 2);
    if (state != clamped) {
      state = clamped;
    }
  }
}

/// Halaman Tentang & Pengaturan TERRA berstruktur 3 sub-tab ringkas:
/// 0. Pengaturan (Tema Tampilan & Pembaruan Aplikasi OTA)
/// 1. Alarm & Izin (Suara Peringatan, Pemantauan Latar, Izin Android, Tes Pop-Up)
/// 2. Informasi (Perangkat Node-01 & Dossier Teknis: Kalibrasi ML, Rilis, Jurnal, Tim)
class AboutScreen extends ConsumerStatefulWidget {
  const AboutScreen({super.key, required this.user});

  final AppUser user;

  @override
  ConsumerState<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends ConsumerState<AboutScreen> {
  bool _isSigningOut = false;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final monitorStatus = ref.watch(backgroundMonitorStatusProvider);
    final updateState = ref.watch(appUpdateControllerProvider);
    final anchors = ref.watch(geoSpotlightRegistryProvider);
    final activeTab = ref.watch(aboutTabProvider);
    final needsAlertAttention =
        monitorStatus.isSupported &&
        monitorStatus.monitorEnabled &&
        !monitorStatus.hasAllRecommendedPermissions;

    return ColoredBox(
      color: palette.background,
      child: SafeArea(
        bottom: false,
        child: ListView(
          // ignore: deprecated_member_use
          cacheExtent: 3000,
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Expanded(
                  child: Text(
                    'Tentang',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TerraTypography.display(
                      palette.textPrimary,
                      size: 24,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'TERRA ${AppVersionMeta.displayVersion}',
                  style: TerraTypography.monoLabel(
                    palette.textMuted,
                    size: 11,
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Tracking Earth Risk & Real-time Alert',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TerraTypography.caption(palette.textMuted, size: 12),
            ),
            const SizedBox(height: 14),
            _AccountPlate(
              user: widget.user,
              isSigningOut: _isSigningOut,
              onSignOut: _confirmAndSignOut,
            ),
            const SizedBox(height: 14),
            _AboutTabBar(
              activeIndex: activeTab,
              hasUpdateBadge: updateState.hasAvailableUpdate,
              hasAlertBadge: needsAlertAttention,
              onSelected: (idx) =>
                  ref.read(aboutTabProvider.notifier).select(idx),
            ),
            const SizedBox(height: 14),
            AnimatedSwitcher(
              duration: TerraMotion.duration(context, TerraMotion.fast),
              switchInCurve: TerraMotion.curveOut,
              switchOutCurve: TerraMotion.curveIn,
              layoutBuilder: (currentChild, previousChildren) => Stack(
                alignment: Alignment.topCenter,
                children: [
                  ...previousChildren,
                  ?currentChild,
                ],
              ),
              child: switch (activeTab) {
                0 => _SettingsTabBody(
                  key: const ValueKey<int>(0),
                  themeMode: themeMode,
                  updateState: updateState,
                  themeAnchorKey: anchors[GeoTargetId.aboutThemeToggle],
                ),
                1 => _AlertsTabBody(
                  key: const ValueKey<int>(1),
                  monitorStatus: monitorStatus,
                  warningSoundAnchorKey: anchors[GeoTargetId.aboutWarningSound],
                  backgroundAnchorKey:
                      anchors[GeoTargetId.aboutBackgroundMonitor],
                ),
                _ => _InfoTabBody(
                  key: const ValueKey<int>(2),
                  teamAnchorKey: anchors[GeoTargetId.aboutTeamInfo],
                  onOpenCalibration: () => _openSheet(
                    context,
                    title: 'Ambang Kalibrasi ML ESP32',
                    child: const _CalibrationSheetBody(),
                  ),
                  onOpenChangelog: () => _openSheet(
                    context,
                    title: 'Catatan Rilis',
                    child: const _ChangelogSheetBody(),
                  ),
                  onOpenReference: () => _openSheet(
                    context,
                    title: 'Referensi Jurnal Utama',
                    child: const _ReferenceSheetBody(),
                  ),
                  onOpenTeam: () => _openSheet(
                    context,
                    title: 'Tim Pengembang · IK-2B',
                    child: const _TeamSheetBody(),
                  ),
                ),
              },
            ),
          ],
        ),
      ),
    );
  }

  void _openSheet(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    final palette = TerraPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: palette.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.82,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.line,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TerraTypography.title(
                            palette.textPrimary,
                            size: 17,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        tooltip: 'Tutup',
                        icon: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: palette.textMuted,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 44,
                          minHeight: 44,
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, thickness: 1, color: palette.line),
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    child: child,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmAndSignOut() async {
    if (_isSigningOut) {
      return;
    }
    final confirmed = await Navigator.of(context, rootNavigator: true).push<bool>(
      TerraMotion.buildModalRoute<bool>(
        context,
        barrierDismissible: true,
        barrierLabel: 'Konfirmasi keluar akun',
        barrierAlpha: 0.62,
        builder: (dialogContext) => const _SignOutConfirmDialog(),
      ),
    );
    if (confirmed == true && mounted) {
      await _signOut();
    }
  }

  Future<void> _signOut() async {
    if (_isSigningOut) {
      return;
    }
    setState(() => _isSigningOut = true);
    try {
      await ref.read(alarmSoundGatewayProvider).stop();
      ref.read(aiAgentControllerProvider.notifier).clearConversation();
      await ref.read(backgroundMonitorGatewayProvider).stopMonitoring();
      await ref.read(aiDraftStorageProvider).clearDraft();
      await ref.read(authRepositoryProvider).signOut();
    } on Object catch (error) {
      debugPrint('TERRA: gagal keluar akun: $error');
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Gagal keluar dari akun. Coba beberapa saat lagi.'),
          ),
        );
    } finally {
      if (mounted) {
        setState(() => _isSigningOut = false);
      }
    }
  }
}

class _SignOutConfirmDialog extends StatelessWidget {
  const _SignOutConfirmDialog();

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    return Dialog(
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: palette.line),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Keluar dari TERRA?',
              style: TerraTypography.title(palette.textPrimary, size: 17),
            ),
            const SizedBox(height: 8),
            Text(
              'Pemantauan alarm latar pada perangkat ini akan dihentikan '
              'sementara sampai Anda masuk kembali.',
              style: TerraTypography.body(
                palette.textSecondary,
                size: 13,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      foregroundColor: palette.textPrimary,
                      side: BorderSide(color: palette.line),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Tetap Masuk',
                        maxLines: 1,
                        style: TerraTypography.bodyStrong(
                          palette.textPrimary,
                          size: 12.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      backgroundColor: palette.danger,
                      foregroundColor: palette.onDangerSolid,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Keluar Sekarang',
                        maxLines: 1,
                        style: TerraTypography.bodyStrong(
                          palette.onDangerSolid,
                          size: 12.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutTabBar extends StatelessWidget {
  const _AboutTabBar({
    required this.activeIndex,
    required this.hasUpdateBadge,
    required this.hasAlertBadge,
    required this.onSelected,
  });

  final int activeIndex;
  final bool hasUpdateBadge;
  final bool hasAlertBadge;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final tabs = [
      (
        label: 'Pengaturan',
        icon: Icons.tune_rounded,
        dotColor: hasUpdateBadge ? palette.accent : null,
      ),
      (
        label: 'Alarm & Izin',
        icon: Icons.notifications_active_outlined,
        dotColor: hasAlertBadge ? palette.warning : null,
      ),
      (
        label: 'Informasi',
        icon: Icons.info_outline_rounded,
        dotColor: null,
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.line),
      ),
      child: Row(
        children: [
          for (var i = 0; i < tabs.length; i++)
            Expanded(
              child: _AboutTabSegment(
                label: tabs[i].label,
                icon: tabs[i].icon,
                selected: activeIndex == i,
                dotColor: tabs[i].dotColor,
                onTap: () => onSelected(i),
              ),
            ),
        ],
      ),
    );
  }
}

class _AboutTabSegment extends StatelessWidget {
  const _AboutTabSegment({
    required this.label,
    required this.icon,
    required this.selected,
    required this.dotColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color? dotColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final fg = selected ? palette.textPrimary : palette.textMuted;
    final iconColor = selected ? palette.accent : palette.textMuted;

    return Semantics(
      button: true,
      selected: selected,
      label: 'Tab $label',
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: AnimatedContainer(
            duration: TerraMotion.duration(context, TerraMotion.fast),
            constraints: const BoxConstraints(minHeight: 42),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? colors.navActiveSurface : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: selected
                    ? palette.accent.withValues(alpha: 0.35)
                    : Colors.transparent,
              ),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 15, color: iconColor),
                  const SizedBox(width: 5),
                  Text(
                    label,
                    maxLines: 1,
                    style: TerraTypography.caption(fg, size: 11.5, height: 1)
                        .copyWith(
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                  ),
                  if (dotColor != null) ...[
                    const SizedBox(width: 4),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: dotColor,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SettingsTabBody extends StatelessWidget {
  const _SettingsTabBody({
    super.key,
    required this.themeMode,
    required this.updateState,
    required this.themeAnchorKey,
  });

  final ThemeMode themeMode;
  final AppUpdateState updateState;
  final GlobalKey? themeAnchorKey;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GroupedPlate(
          children: [
            KeyedSubtree(
              key: themeAnchorKey,
              child: _AppearanceRow(themeMode: themeMode),
            ),
            const _DashboardLocationCardRow(),
            _AppUpdateSection(state: updateState),
          ],
        ),
      ],
    );
  }
}

class _AlertsTabBody extends StatelessWidget {
  const _AlertsTabBody({
    super.key,
    required this.monitorStatus,
    required this.warningSoundAnchorKey,
    required this.backgroundAnchorKey,
  });

  final BackgroundMonitorStatus monitorStatus;
  final GlobalKey? warningSoundAnchorKey;
  final GlobalKey? backgroundAnchorKey;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GroupedPlate(
          children: [
            KeyedSubtree(
              key: warningSoundAnchorKey,
              child: const _WarningSoundSection(),
            ),
            if (monitorStatus.isSupported)
              KeyedSubtree(
                key: backgroundAnchorKey,
                child: _BackgroundAlertSection(status: monitorStatus),
              )
            else
              Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  'Pemantauan latar belakang dan pop-up darurat hanya '
                  'tersedia pada perangkat Android.',
                  style: TerraTypography.caption(palette.textMuted, size: 12),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _InfoTabBody extends StatelessWidget {
  const _InfoTabBody({
    super.key,
    required this.teamAnchorKey,
    required this.onOpenCalibration,
    required this.onOpenChangelog,
    required this.onOpenReference,
    required this.onOpenTeam,
  });

  final GlobalKey? teamAnchorKey;
  final VoidCallback onOpenCalibration;
  final VoidCallback onOpenChangelog;
  final VoidCallback onOpenReference;
  final VoidCallback onOpenTeam;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SystemHardwarePlate(),
        const SizedBox(height: 12),
        _GroupedPlate(
          children: [
            _DossierRow(
              icon: Icons.tune_rounded,
              title: 'Ambang Kalibrasi ML ESP32',
              subtitle:
                  '${ThresholdConfig.tiltWaspada.round()}° / '
                  '${ThresholdConfig.tiltBahaya.round()}°-'
                  '${ThresholdConfig.tiltBahayaNormal.round()}° · '
                  '${ThresholdConfig.soilBasahMaxAdc} ADC · '
                  '${ThresholdConfig.soilLembapMaxAdc} ADC',
              onTap: onOpenCalibration,
            ),
            _DossierRow(
              icon: Icons.history_edu_rounded,
              title: 'Catatan Rilis',
              subtitle:
                  '${AppVersionMeta.displayVersion} · '
                  '${terraChangelogReleases.length} riwayat versi',
              onTap: onOpenChangelog,
            ),
            _DossierRow(
              icon: Icons.menu_book_outlined,
              title: 'Referensi Jurnal Utama',
              subtitle: 'Geoscience Frontiers (2026) · Q1',
              onTap: onOpenReference,
            ),
            _DossierRow(
              key: teamAnchorKey,
              icon: Icons.groups_outlined,
              title: 'Tim Pengembang · IK-2B',
              subtitle: '6 anggota · Kelompok Aphelion',
              onTap: onOpenTeam,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'POLINES · D3 Teknik Informatika · IoT Semester 3\n'
          'Dosen: Liliek Triyono, S.T., M.Kom.',
          textAlign: TextAlign.center,
          style: TerraTypography.monoLabel(
            palette.textMuted,
            size: 10.5,
            weight: FontWeight.w500,
          ).copyWith(height: 1.5),
        ),
      ],
    );
  }
}

class _SystemHardwarePlate extends StatelessWidget {
  const _SystemHardwarePlate();

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    const chips = [
      '${SensorLabels.tilt} · Kemiringan & Getaran',
      '${SensorLabels.moisture} · Kadar Air Tanah',
      '${SensorLabels.air} · Suhu & Udara',
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.memory_rounded, size: 16, color: palette.accent),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    SensorLabels.node,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TerraTypography.bodyStrong(
                      palette.textPrimary,
                      size: 13,
                    ),
                  ),
                ),
                Text(
                  'ESP32',
                  style: TerraTypography.monoLabel(
                    palette.textMuted,
                    size: 10.5,
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final label in chips)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4.5,
                    ),
                    decoration: BoxDecoration(
                      color: palette.surfaceAlt,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: palette.line),
                    ),
                    child: Text(
                      label,
                      style: TerraTypography.monoLabel(
                        palette.textSecondary,
                        size: 10.5,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GroupedPlate extends StatelessWidget {
  const _GroupedPlate({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.line),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: palette.line),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _AccountPlate extends StatelessWidget {
  const _AccountPlate({
    required this.user,
    required this.isSigningOut,
    required this.onSignOut,
  });

  final AppUser user;
  final bool isSigningOut;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            TerraUserAvatar(user: user, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.namaTampilan,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TerraTypography.section(
                      palette.textPrimary,
                      size: 14.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user.email.isNotEmpty
                        ? user.email
                        : 'Masuk dengan akun Google',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TerraTypography.caption(
                      palette.textMuted,
                      size: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: isSigningOut ? null : onSignOut,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(64, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                foregroundColor: palette.dangerText,
                side: BorderSide(color: palette.danger.withValues(alpha: 0.45)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: isSigningOut
                  ? SizedBox.square(
                      dimension: 15,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: palette.dangerText,
                      ),
                    )
                  : Text(
                      'Keluar',
                      style: TerraTypography.caption(
                        palette.dangerText,
                        size: 12,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppearanceRow extends ConsumerWidget {
  const _AppearanceRow({required this.themeMode});

  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = TerraPalette.of(context);

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tampilan',
            style: TerraTypography.bodyStrong(palette.textPrimary, size: 13.5),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: palette.surfaceAlt,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: palette.line),
            ),
            child: Row(
              children: [
                _ThemeSegment(
                  mode: ThemeMode.light,
                  label: 'Terang',
                  icon: Icons.light_mode_outlined,
                  selected: themeMode == ThemeMode.light,
                ),
                _ThemeSegment(
                  mode: ThemeMode.dark,
                  label: 'Gelap',
                  icon: Icons.dark_mode_outlined,
                  selected: themeMode == ThemeMode.dark,
                ),
                _ThemeSegment(
                  mode: ThemeMode.system,
                  label: 'Sistem',
                  icon: Icons.smartphone_outlined,
                  selected: themeMode == ThemeMode.system,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardLocationCardRow extends ConsumerWidget {
  const _DashboardLocationCardRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final visible = ref.watch(dashboardLocationCardVisibleProvider);

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Peta Lokasi di Beranda',
                      style: TerraTypography.bodyStrong(
                        palette.textPrimary,
                        size: 13.5,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: visible ? colors.safeSoft : palette.surfaceAlt,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        visible ? 'Tampil' : 'Sembunyi',
                        maxLines: 1,
                        style: TerraTypography.monoLabel(
                          visible ? palette.safeText : palette.textMuted,
                          size: 10,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  visible
                      ? 'Kartu lokasi GPS Node-01 dan peta mini tampil di Beranda.'
                      : 'Kartu peta disembunyikan agar tampilan Beranda lebih ringkas.',
                  style: TerraTypography.caption(palette.textMuted, size: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            label: 'Tampilkan peta lokasi di Beranda',
            toggled: visible,
            child: Switch.adaptive(
              value: visible,
              onChanged: (value) => unawaited(
                ref
                    .read(dashboardLocationCardVisibleProvider.notifier)
                    .setVisible(value),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Baris pengaturan "Suara Peringatan" yang menyatu rapi di pelat Alarm & Izin.
///
/// Catatan: toggle HANYA mematikan suara in-app (pemutar audio). Pop-up visual
/// dan haptic tetap aktif. Suara notifikasi tray mengikuti channel/pengaturan
/// sistem Android, bukan toggle ini.
class _WarningSoundSection extends ConsumerWidget {
  const _WarningSoundSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final enabled = ref.watch(warningSoundEnabledProvider);

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Suara Peringatan',
                          style: TerraTypography.bodyStrong(
                            palette.textPrimary,
                            size: 13.5,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: enabled
                                ? colors.safeSoft
                                : palette.surfaceAlt,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            enabled ? 'Aktif' : 'Senyap',
                            maxLines: 1,
                            style: TerraTypography.monoLabel(
                              enabled ? palette.safeText : palette.textMuted,
                              size: 10,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      enabled
                          ? 'WASPADA berbunyi sekali, BAHAYA berulang sampai '
                                'ditanggapi.'
                          : 'Suara in-app mati. Pop-up dan getaran tetap '
                                'aktif.',
                      style: TerraTypography.caption(
                        palette.textMuted,
                        size: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch.adaptive(
                value: enabled,
                onChanged: (value) {
                  unawaited(
                    ref
                        .read(warningSoundEnabledProvider.notifier)
                        .setEnabled(value),
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Hanya mengatur bunyi di dalam aplikasi; notifikasi bilah status '
            'mengikuti pengaturan Android.',
            style: TerraTypography.caption(palette.textMuted, size: 11),
          ),
        ],
      ),
    );
  }
}

class _ThemeSegment extends ConsumerWidget {
  const _ThemeSegment({
    required this.mode,
    required this.label,
    required this.icon,
    required this.selected,
  });

  final ThemeMode mode;
  final String label;
  final IconData icon;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = TerraPalette.of(context);
    final fg = selected ? palette.ctaForeground : palette.textMuted;

    return Expanded(
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => ref.read(themeModeProvider.notifier).setMode(mode),
          borderRadius: BorderRadius.circular(8),
          child: AnimatedContainer(
            duration: TerraMotion.duration(context, TerraMotion.fast),
            constraints: const BoxConstraints(minHeight: 38),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
            decoration: BoxDecoration(
              color: selected ? palette.ctaBackground : null,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TerraTypography.caption(fg, size: 11.5, height: 1)
                        .copyWith(
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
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

class _BackgroundAlertSection extends ConsumerStatefulWidget {
  const _BackgroundAlertSection({required this.status});

  final BackgroundMonitorStatus status;

  @override
  ConsumerState<_BackgroundAlertSection> createState() =>
      _BackgroundAlertSectionState();
}

class _BackgroundAlertSectionState
    extends ConsumerState<_BackgroundAlertSection>
    with WidgetsBindingObserver {
  bool _showGrantedPermissions = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(ref.read(backgroundMonitorStatusProvider.notifier).refresh());
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(ref.read(backgroundMonitorStatusProvider.notifier).refresh());
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final status = widget.status;
    final gateway = ref.read(backgroundMonitorGatewayProvider);

    final (String pillLabel, Color pillColor, Color pillSurface) =
        !status.monitorEnabled
        ? ('Nonaktif', palette.textMuted, palette.surfaceAlt)
        : status.hasAllRecommendedPermissions
        ? ('Aktif', palette.safeText, colors.safeSoft)
        : ('Perlu Izin', palette.warningText, colors.warningSoft);

    final permissionItems = <({
      String title,
      String subtitle,
      bool granted,
      Future<void> Function() onConfigure,
    })>[
      (
        title: 'Notifikasi Android',
        subtitle: 'Kirim peringatan darurat di bilah status',
        granted: status.notificationsEnabled,
        onConfigure: gateway.openNotificationSettings,
      ),
      (
        title: 'Pop-Up di Atas Aplikasi',
        subtitle: 'Munculkan layar BAHAYA saat app ditutup',
        granted: status.overlayEnabled,
        onConfigure: gateway.openOverlaySettings,
      ),
      if (status.androidSdkInt >= 34)
        (
          title: 'Layar Penuh Darurat',
          subtitle: 'Buka pop-up otomatis saat layar terkunci',
          granted: status.fullScreenIntentEnabled,
          onConfigure: gateway.openFullScreenIntentSettings,
        ),
      (
        title: 'Bebas Hemat Baterai',
        subtitle: 'Jaga layanan latar tidak dimatikan sistem',
        granted: status.ignoringBatteryOptimizations,
        onConfigure: gateway.openBatteryOptimizationSettings,
      ),
      if (status.isMiuiDevice && status.hasAllMiuiPermissions) ...[
        (
          title: 'Mulai Otomatis (MIUI)',
          subtitle: 'Izinkan TERRA aktif otomatis di latar',
          granted: status.miuiAutostartGranted,
          onConfigure: gateway.openMiuiAutostartSettings,
        ),
        (
          title: 'Pop-Up & Layar Kunci (MIUI)',
          subtitle: 'Izinkan pop-up latar & tampil di layar kunci',
          granted: status.miuiPopupPermissionGranted,
          onConfigure: gateway.openMiuiPopupPermissionSettings,
        ),
      ],
    ];

    final standardGranted =
        status.notificationsEnabled &&
        status.overlayEnabled &&
        !status.needsFullScreenIntentPermission &&
        status.ignoringBatteryOptimizations;
    final showList = !standardGranted || _showGrantedPermissions;

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'Pemantauan Latar Belakang',
                          style: TerraTypography.bodyStrong(
                            palette.textPrimary,
                            size: 13.5,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: pillSurface,
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            pillLabel,
                            maxLines: 1,
                            style: TerraTypography.monoLabel(
                              pillColor,
                              size: 10,
                              weight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      status.monitorEnabled
                          ? 'Layanan latar memantau alarm BAHAYA Node-01.'
                          : 'Aktifkan untuk menerima alarm BAHAYA di latar.',
                      style: TerraTypography.caption(
                        palette.textMuted,
                        size: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch.adaptive(
                value: status.monitorEnabled,
                onChanged: (value) {
                  unawaited(
                    ref
                        .read(backgroundMonitorStatusProvider.notifier)
                        .setEnabled(value),
                  );
                },
              ),
            ],
          ),
          if (status.hasAllRecommendedPermissions) ...[
            const SizedBox(height: 8),
            InkWell(
              onTap: () => setState(
                () => _showGrantedPermissions = !_showGrantedPermissions,
              ),
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 15,
                      color: palette.safeText,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '${permissionItems.length}/${permissionItems.length} izin sistem aktif',
                        style: TerraTypography.monoLabel(
                          palette.textSecondary,
                          size: 11,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Icon(
                      _showGrantedPermissions
                          ? Icons.keyboard_arrow_up_rounded
                          : Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: palette.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (showList) ...[
            const SizedBox(height: 8),
            for (var i = 0; i < permissionItems.length; i++) ...[
              if (i > 0) Divider(height: 1, thickness: 1, color: palette.line),
              _PermissionRow(
                title: permissionItems[i].title,
                subtitle: permissionItems[i].subtitle,
                granted: permissionItems[i].granted,
                onConfigure: () => unawaited(permissionItems[i].onConfigure()),
              ),
            ],
          ],
          if (status.shouldShowMiuiCard) ...[
            const SizedBox(height: 10),
            MiuiBackgroundPermissionsCard(
              autostartGranted: status.miuiAutostartGranted,
              popupGranted: status.miuiPopupPermissionGranted,
              autostartAutoDetected: status.miuiAutostartAutoDetected,
              popupAutoDetected: status.miuiPopupAutoDetected,
              onOpenAutostart: () =>
                  unawaited(gateway.openMiuiAutostartSettings()),
              onOpenPopupPermissions: () =>
                  unawaited(gateway.openMiuiPopupPermissionSettings()),
              onToggleAutostartConfirmed: (val) => unawaited(
                ref
                    .read(backgroundMonitorStatusProvider.notifier)
                    .setMiuiPermissionConfirmed(
                      key: 'autostart',
                      confirmed: val,
                    ),
              ),
              onTogglePopupConfirmed: (val) => unawaited(
                ref
                    .read(backgroundMonitorStatusProvider.notifier)
                    .setMiuiPermissionConfirmed(
                      key: 'popup',
                      confirmed: val,
                    ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          BackgroundOverlayTestAction(status: status),
          const SizedBox(height: 8),
          Text(
            'Pemantauan tetap siaga saat ditutup dari Recent Apps. '
            'Paksa Henti (Force Stop) dari Pengaturan HP akan menghentikan '
            'seluruh layanan Android sampai TERRA dibuka kembali.',
            style: TerraTypography.caption(palette.textMuted, size: 11),
          ),
        ],
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onConfigure,
  });

  final String title;
  final String subtitle;
  final bool granted;
  final VoidCallback onConfigure;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(
            granted ? Icons.check_circle_rounded : Icons.error_outline_rounded,
            size: 16,
            color: granted ? palette.safeText : palette.warningText,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TerraTypography.bodyStrong(
                    palette.textPrimary,
                    size: 12.5,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TerraTypography.caption(palette.textMuted, size: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (granted)
            Text(
              'Aktif',
              style: TerraTypography.monoLabel(
                palette.safeText,
                size: 10.5,
                weight: FontWeight.w700,
              ),
            )
          else
            OutlinedButton(
              onPressed: onConfigure,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(60, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                foregroundColor: palette.textPrimary,
                side: BorderSide(color: palette.line),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Atur',
                style: TerraTypography.caption(
                  palette.textPrimary,
                  size: 11.5,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }
}

class _AppUpdateSection extends ConsumerStatefulWidget {
  const _AppUpdateSection({required this.state});

  final AppUpdateState state;

  @override
  ConsumerState<_AppUpdateSection> createState() => _AppUpdateSectionState();
}

class _AppUpdateSectionState extends ConsumerState<_AppUpdateSection>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(
        ref
            .read(appUpdateControllerProvider.notifier)
            .resumeInstallAfterPermission(),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final state = widget.state;
    final hasUpdate = state.hasAvailableUpdate;
    final update = state.availableUpdate;

    final (String pillLabel, Color pillColor, Color pillSurface) =
        switch (state.phase) {
          AppUpdatePhase.checking => (
            'Memeriksa',
            palette.textSecondary,
            palette.surfaceAlt,
          ),
          AppUpdatePhase.downloading => (
            'Mengunduh',
            palette.textPrimary,
            palette.surfaceAlt,
          ),
          AppUpdatePhase.permissionRequired => (
            'Perlu Izin',
            palette.warningText,
            colors.warningSoft,
          ),
          AppUpdatePhase.error => (
            'Gagal',
            palette.dangerText,
            colors.dangerSoft,
          ),
          _ when hasUpdate => (
            'Tersedia ${update!.normalizedVersionLabel}',
            palette.warningText,
            colors.warningSoft,
          ),
          AppUpdatePhase.upToDate => (
            'Terbaru',
            palette.safeText,
            colors.safeSoft,
          ),
          _ => ('Siap', palette.textMuted, palette.surfaceAlt),
        };

    final subtitle = switch (state.phase) {
      AppUpdatePhase.checking => 'Memeriksa rilis terbaru di server TERRA...',
      AppUpdatePhase.upToDate => 'Sudah menggunakan versi TERRA terbaru.',
      AppUpdatePhase.error when state.errorMessage != null =>
        state.errorMessage!,
      _ when hasUpdate =>
        'Pembaruan ${update!.normalizedVersionLabel} '
            '(Build ${update.buildNumber}) siap dipasang.',
      _ =>
        'Versi terpasang: ${state.installed.displayVersion} '
            '(Build ${state.installed.buildNumber})',
    };

    return Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pembaruan Aplikasi',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TerraTypography.bodyStrong(
                    palette.textPrimary,
                    size: 13.5,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 2.5,
                ),
                decoration: BoxDecoration(
                  color: pillSurface,
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  pillLabel,
                  maxLines: 1,
                  style: TerraTypography.monoLabel(
                    pillColor,
                    size: 10,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TerraTypography.caption(
              state.phase == AppUpdatePhase.error
                  ? palette.dangerText
                  : palette.textMuted,
              size: 12,
            ),
          ),
          const SizedBox(height: 10),
          TerraTapScale(
            enabled:
                state.phase != AppUpdatePhase.checking &&
                state.phase != AppUpdatePhase.downloading,
            child: SizedBox(
              width: double.infinity,
              height: 44,
              child: hasUpdate
                  ? FilledButton.icon(
                      onPressed: () {
                        unawaited(
                          Navigator.of(context, rootNavigator: true).push(
                            TerraMotion.buildModalRoute<void>(
                              context,
                              barrierDismissible: !state.isForceUpdate,
                              barrierLabel: 'Pembaruan aplikasi',
                              barrierAlpha: 0.64,
                              builder: (_) => const AppUpdateDialog(),
                            ),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: palette.ctaBackground,
                        foregroundColor: palette.ctaForeground,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.download_rounded, size: 17),
                      label: Text(
                        'Lihat & Pasang Pembaruan',
                        style: TerraTypography.bodyStrong(
                          palette.ctaForeground,
                          size: 13,
                        ),
                      ),
                    )
                  : OutlinedButton.icon(
                      onPressed:
                          state.phase == AppUpdatePhase.checking ||
                              state.phase == AppUpdatePhase.downloading
                          ? null
                          : () {
                              unawaited(
                                ref
                                    .read(appUpdateControllerProvider.notifier)
                                    .checkForUpdate(silent: false),
                              );
                            },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.textPrimary,
                        side: BorderSide(color: palette.line),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 17),
                      label: Text(
                        'Periksa Pembaruan',
                        style: TerraTypography.bodyStrong(
                          palette.textPrimary,
                          size: 13,
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DossierRow extends StatelessWidget {
  const _DossierRow({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Icon(icon, size: 18, color: palette.textMuted),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TerraTypography.bodyStrong(
                        palette.textPrimary,
                        size: 13.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TerraTypography.monoLabel(
                        palette.textMuted,
                        size: 10.5,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: palette.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CalibrationSheetBody extends StatelessWidget {
  const _CalibrationSheetBody();

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final items = [
      (
        label: 'Kemiringan WASPADA (ADXL345)',
        value:
            '>= ${formatAngle(ThresholdConfig.tiltWaspada)} '
            '(jendela 2 dtk, histeresis ${formatAngle(ThresholdConfig.tiltHysteresis)})',
        color: palette.warning,
      ),
      (
        label: 'Kemiringan BAHAYA (ADXL345)',
        value:
            'Tanah BASAH >= ${formatAngle(ThresholdConfig.tiltBahaya)} · '
            'LEMBAP/KERING >= ${formatAngle(ThresholdConfig.tiltBahayaNormal)}',
        color: palette.danger,
      ),
      (
        label: 'Zonasi Kelembapan (K-Means 1D)',
        value:
            'BASAH < ${ThresholdConfig.soilBasahMaxAdc} ADC '
            '(>= ${formatPercent(ThresholdConfig.moistureBahaya)}) · '
            'LEMBAP < ${ThresholdConfig.soilLembapMaxAdc} ADC '
            '(>= ${formatPercent(ThresholdConfig.moistureWaspada)})',
        color: colors.chartMoisture,
      ),
      (
        label: 'Getaran & Batas Data Usang',
        value:
            'Kejadian getaran > ${formatGram(ThresholdConfig.vibrationEventThreshold)} · '
            'Usang > ${ThresholdConfig.dataStaleAfter.inSeconds} dtk · '
            'Tren ${ThresholdConfig.trendWindow.inMinutes} mnt',
        color: palette.accent,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Referensi batas keputusan firmware ESP32 dari kalibrasi akuarium '
          '10 sesi (status UI tetap passthrough langsung dari node).',
          style: TerraTypography.body(palette.textSecondary, size: 13),
        ),
        const SizedBox(height: 16),
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) Divider(height: 20, thickness: 1, color: palette.line),
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: items[i].color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  items[i].label,
                  style: TerraTypography.bodyStrong(
                    palette.textPrimary,
                    size: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 15),
            child: Text(
              items[i].value,
              style: TerraTypography.monoBody(
                palette.textSecondary,
                size: 12,
                weight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ChangelogSheetBody extends StatefulWidget {
  const _ChangelogSheetBody();

  @override
  State<_ChangelogSheetBody> createState() => _ChangelogSheetBodyState();
}

class _ChangelogSheetBodyState extends State<_ChangelogSheetBody> {
  bool _showHistory = false;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final visible = _showHistory
        ? terraChangelogReleases
        : terraChangelogReleases.take(1).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < visible.length; i++) ...[
          if (i > 0) Divider(height: 24, thickness: 1, color: palette.line),
          Row(
            children: [
              Text(
                visible[i].version,
                style: TerraTypography.monoBody(
                  palette.textPrimary,
                  size: 13,
                  weight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                visible[i].dateLabel,
                style: TerraTypography.monoLabel(
                  palette.textMuted,
                  size: 11,
                  weight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            visible[i].title,
            style: TerraTypography.bodyStrong(palette.textPrimary, size: 13.5),
          ),
          const SizedBox(height: 8),
          for (final item in visible[i].changes) ...[
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '\u2022',
                    style: TerraTypography.bodyStrong(
                      palette.textMuted,
                      size: 13,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item,
                      style: TerraTypography.body(
                        palette.textSecondary,
                        size: 12.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
        if (terraChangelogReleases.length > 1) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => setState(() => _showHistory = !_showHistory),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 44),
              foregroundColor: palette.textPrimary,
              side: BorderSide(color: palette.line),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              _showHistory
                  ? 'Sembunyikan rilis sebelumnya'
                  : 'Lihat riwayat rilis sebelumnya',
              style: TerraTypography.caption(
                palette.textPrimary,
                size: 12.5,
              ).copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ],
    );
  }
}

class _ReferenceSheetBody extends StatelessWidget {
  const _ReferenceSheetBody();

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Amirthavarshini, R., Shamil, A. I. M., Raaj, P. S. A., & '
          'Kanimozhi, G. (2026). Harnessing LoRa for real-time landslide '
          'monitoring and early alerts in Kerala\'s terrain. Geoscience '
          'Frontiers, 17, 102242.',
          style: TerraTypography.body(palette.textPrimary, size: 13.5),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: palette.surfaceAlt,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: palette.line),
          ),
          child: Text(
            'DOI 10.1016/j.gsf.2025.102242 · Q1 · Open Access',
            style: TerraTypography.monoLabel(
              palette.textSecondary,
              size: 11,
              weight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _TeamSheetBody extends StatelessWidget {
  const _TeamSheetBody();

  static const _members = [
    (name: 'Jizdan Yuflikh R.', role: 'Ketua / Firmware'),
    (name: 'Haqqi Raya S.', role: 'Hardware / Liaison'),
    (name: 'Kafka Nafisa', role: 'Flutter Mobile / Liaison'),
    (name: 'Anisa Aulia', role: 'Geoteknik / QA'),
    (name: 'Nazriel Farras K.P.S', role: 'Mekanikal / Media'),
    (name: 'Raffael Deannova I.F', role: 'QoS / ML'),
  ];

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Column(
      children: [
        for (var i = 0; i < _members.length; i++) ...[
          if (i > 0) Divider(height: 18, thickness: 1, color: palette.line),
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: palette.surfaceAlt,
                  border: Border.all(color: palette.line),
                ),
                child: Text(
                  formatInitial(_members[i].name),
                  style: TerraTypography.monoLabel(
                    palette.textPrimary,
                    size: 12.5,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _members[i].name,
                      style: TerraTypography.bodyStrong(
                        palette.textPrimary,
                        size: 13.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _members[i].role,
                      style: TerraTypography.monoLabel(
                        palette.textMuted,
                        size: 11,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
