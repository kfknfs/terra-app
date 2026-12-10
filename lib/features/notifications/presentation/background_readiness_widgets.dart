import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/motion/terra_motion.dart';
import '../../../core/theme/terra_palette.dart';
import '../../../core/theme/terra_typography.dart';
import '../domain/background_monitor_gateway.dart';
import '../providers/notification_providers.dart';

/// Membuka lembar panduan sekali pakai agar pengguna mengaktifkan izin overlay
/// dan bebas hemat baterai sehingga pop-up BAHAYA dapat melayang di atas app lain.
Future<void> showBackgroundPermissionSetupSheet(BuildContext context) {
  final palette = TerraPalette.of(context);
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: palette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const BackgroundPermissionSetupSheet(),
  );
}

/// Isi bottom sheet panduan izin pemantauan latar & floating overlay Android.
class BackgroundPermissionSetupSheet extends ConsumerStatefulWidget {
  const BackgroundPermissionSetupSheet({super.key});

  @override
  ConsumerState<BackgroundPermissionSetupSheet> createState() =>
      _BackgroundPermissionSetupSheetState();
}

class _BackgroundPermissionSetupSheetState
    extends ConsumerState<BackgroundPermissionSetupSheet>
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
      unawaited(ref.read(backgroundMonitorStatusProvider.notifier).refresh());
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final status = ref.watch(backgroundMonitorStatusProvider);
    final gateway = ref.read(backgroundMonitorGatewayProvider);
    final coreReady =
        status.overlayEnabled &&
        status.ignoringBatteryOptimizations &&
        status.hasAllMiuiPermissions;

    final items = <({
      String title,
      String subtitle,
      bool granted,
      bool priority,
      Future<void> Function() onConfigure,
    })>[
      (
        title: 'Pop-Up di Atas Aplikasi',
        subtitle: 'Munculkan kartu BAHAYA langsung saat membuka aplikasi lain',
        granted: status.overlayEnabled,
        priority: true,
        onConfigure: gateway.openOverlaySettings,
      ),
      (
        title: 'Bebas Hemat Baterai',
        subtitle: 'Cegah sistem memutus layanan pemantau latar Node-01',
        granted: status.ignoringBatteryOptimizations,
        priority: true,
        onConfigure: gateway.openBatteryOptimizationSettings,
      ),
      if (status.androidSdkInt >= 34)
        (
          title: 'Layar Penuh Darurat',
          subtitle: 'Tampilkan alarm penuh ketika layar HP terkunci',
          granted: status.fullScreenIntentEnabled,
          priority: false,
          onConfigure: gateway.openFullScreenIntentSettings,
        ),
      (
        title: 'Notifikasi Android',
        subtitle: 'Kirim peringatan WASPADA & BAHAYA di bilah status',
        granted: status.notificationsEnabled,
        priority: false,
        onConfigure: gateway.openNotificationSettings,
      ),
    ];

    return SafeArea(
      top: false,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.90,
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
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Siapkan Pop-Up Darurat Latar',
                      style: TerraTypography.title(
                        palette.textPrimary,
                        size: 17,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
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
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: coreReady
                            ? colors.safeSoft
                            : palette.surfaceAlt,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: coreReady
                              ? palette.safe.withValues(alpha: 0.35)
                              : palette.line,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            coreReady
                                ? Icons.verified_user_outlined
                                : Icons.layers_outlined,
                            size: 18,
                            color: coreReady
                                ? palette.safeText
                                : palette.accent,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              coreReady
                                  ? 'Izin utama sudah aktif. Pop-up BAHAYA siap '
                                        'tampil di atas aplikasi lain.'
                                  : 'Aktifkan izin berikut agar kartu BAHAYA bisa '
                                        'muncul otomatis saat Anda membuka '
                                        'aplikasi lain atau saat layar terkunci.',
                              style: TerraTypography.body(
                                palette.textSecondary,
                                size: 12.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0)
                        Divider(height: 1, thickness: 1, color: palette.line),
                      _SetupPermissionRow(
                        title: items[i].title,
                        subtitle: items[i].subtitle,
                        granted: items[i].granted,
                        onConfigure: () => unawaited(items[i].onConfigure()),
                      ),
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
                  ],
                ),
              ),
            ),
            Divider(height: 1, thickness: 1, color: palette.line),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              child: TerraTapScale(
                child: SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: coreReady
                      ? FilledButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: FilledButton.styleFrom(
                            backgroundColor: palette.ctaBackground,
                            foregroundColor: palette.ctaForeground,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            'Selesai',
                            style: TerraTypography.bodyStrong(
                              palette.ctaForeground,
                              size: 13.5,
                            ),
                          ),
                        )
                      : OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: palette.textPrimary,
                            side: BorderSide(color: palette.line),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: Text(
                            'Nanti Saja',
                            style: TerraTypography.bodyStrong(
                              palette.textPrimary,
                              size: 13.5,
                            ),
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SetupPermissionRow extends StatelessWidget {
  const _SetupPermissionRow({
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
            size: 18,
            color: granted ? palette.safeText : palette.warningText,
          ),
          const SizedBox(width: 10),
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
                    size: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TerraTypography.caption(palette.textMuted, size: 11.5),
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
                size: 11,
                weight: FontWeight.w700,
              ),
            )
          else
            OutlinedButton(
              onPressed: onConfigure,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(64, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                foregroundColor: palette.accent,
                side: BorderSide(color: palette.accent.withValues(alpha: 0.45)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: Text(
                'Atur',
                style: TerraTypography.caption(
                  palette.accent,
                  size: 12,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tombol uji simulasi pop-up overlay darurat dalam 5 detik pada halaman Tentang.
class BackgroundOverlayTestAction extends ConsumerStatefulWidget {
  const BackgroundOverlayTestAction({super.key, required this.status});

  final BackgroundMonitorStatus status;

  @override
  ConsumerState<BackgroundOverlayTestAction> createState() =>
      _BackgroundOverlayTestActionState();
}

class _BackgroundOverlayTestActionState
    extends ConsumerState<BackgroundOverlayTestAction> {
  final ValueNotifier<int> _countdownSeconds = ValueNotifier<int>(0);
  Timer? _countdownTimer;
  bool _submitting = false;
  String _activeTestStatus = 'BAHAYA';

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _countdownSeconds.dispose();
    super.dispose();
  }

  Future<void> _triggerTest({String status = 'BAHAYA'}) async {
    if (_submitting) {
      return;
    }
    final gateway = ref.read(backgroundMonitorGatewayProvider);
    if (!widget.status.overlayEnabled) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: const Text(
              'Aktifkan izin Pop-Up di Atas Aplikasi terlebih dahulu.',
            ),
            action: SnackBarAction(
              label: 'Atur Izin',
              onPressed: () => unawaited(gateway.openOverlaySettings()),
            ),
          ),
        );
      return;
    }

    setState(() {
      _submitting = true;
      _activeTestStatus = status;
    });
    try {
      final scheduled = await gateway.scheduleTestOverlayAlarm(
        delaySeconds: 5,
        status: status,
      );
      if (!mounted) {
        return;
      }
      if (!scheduled) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Gagal menjadwalkan uji pop-up. Pastikan izin overlay aktif.',
              ),
            ),
          );
        return;
      }
      _countdownTimer?.cancel();
      _countdownSeconds.value = 5;
      _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        final next = _countdownSeconds.value - 1;
        if (next <= 0) {
          _countdownSeconds.value = 0;
          timer.cancel();
        } else {
          _countdownSeconds.value = next;
        }
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ValueListenableBuilder<int>(
          valueListenable: _countdownSeconds,
          builder: (context, remaining, _) {
            final isCounting = remaining > 0;
            final isDangerCountdown = isCounting && _activeTestStatus == 'BAHAYA';
            final isWarningCountdown =
                isCounting && _activeTestStatus == 'WASPADA';
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TerraTapScale(
                  enabled: !_submitting && !isCounting,
                  child: SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: (_submitting || isCounting)
                          ? null
                          : () => unawaited(_triggerTest(status: 'BAHAYA')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.accent,
                        side: BorderSide(
                          color: palette.accent.withValues(alpha: 0.45),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.layers_outlined, size: 17),
                      label: Text(
                        isDangerCountdown
                            ? 'Uji Pop-Up Aktif ($remaining dtk)...'
                            : 'Tes Pop-Up Latar (5 dtk)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TerraTypography.bodyStrong(
                          isCounting ? palette.textMuted : palette.accent,
                          size: 12.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                TerraTapScale(
                  enabled: !_submitting && !isCounting,
                  child: SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: (_submitting || isCounting)
                          ? null
                          : () => unawaited(_triggerTest(status: 'WASPADA')),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: palette.warningText,
                        side: BorderSide(
                          color: palette.warning.withValues(alpha: 0.45),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.warning_amber_rounded, size: 17),
                      label: Text(
                        isWarningCountdown
                            ? 'Uji WASPADA Aktif ($remaining dtk)...'
                            : 'Tes Pop-Up WASPADA (5 dtk)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TerraTypography.bodyStrong(
                          isCounting ? palette.textMuted : palette.warningText,
                          size: 12.5,
                        ),
                      ),
                    ),
                  ),
                ),
                if (isCounting) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Simulasi $_activeTestStatus muncul dalam $remaining dtk. '
                    'Silakan pindah ke aplikasi lain, tutup dari Recent Apps, '
                    'atau kunci layar.',
                    style: TerraTypography.caption(
                      palette.textSecondary,
                      size: 11.5,
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

/// Panel panduan izin ekstra khusus perangkat Xiaomi / Redmi / POCO (MIUI/HyperOS)
/// dengan indikator centang otomatis dari MIUI AppOps (plus fallback manual bila
/// ROM tidak mengekspos AppOps). Kartu otomatis disembunyikan setelah kedua izin
/// aktif seluruhnya.
class MiuiBackgroundPermissionsCard extends StatelessWidget {
  const MiuiBackgroundPermissionsCard({
    super.key,
    required this.autostartGranted,
    required this.popupGranted,
    required this.onOpenAutostart,
    required this.onOpenPopupPermissions,
    this.autostartAutoDetected = true,
    this.popupAutoDetected = true,
    this.onToggleAutostartConfirmed,
    this.onTogglePopupConfirmed,
  });

  final bool autostartGranted;
  final bool popupGranted;
  final bool autostartAutoDetected;
  final bool popupAutoDetected;
  final VoidCallback onOpenAutostart;
  final VoidCallback onOpenPopupPermissions;
  final ValueChanged<bool>? onToggleAutostartConfirmed;
  final ValueChanged<bool>? onTogglePopupConfirmed;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final doneCount = (autostartGranted ? 1 : 0) + (popupGranted ? 1 : 0);

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      decoration: BoxDecoration(
        color: colors.warningSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: palette.warning.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.phonelink_setup_rounded,
                size: 16,
                color: palette.warningText,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Izin Tambahan Xiaomi / MIUI',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TerraTypography.bodyStrong(
                    palette.textPrimary,
                    size: 12.5,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$doneCount/2',
                style: TerraTypography.monoLabel(
                  palette.warningText,
                  size: 11,
                  weight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Aktifkan keduanya agar layanan tidak dimatikan MIUI dan pop-up '
            'penuh tampil di atas aplikasi lain maupun layar kunci.',
            style: TerraTypography.caption(
              palette.textSecondary,
              size: 11.5,
            ),
          ),
          const SizedBox(height: 8),
          Divider(
            height: 1,
            thickness: 1,
            color: palette.warning.withValues(alpha: 0.22),
          ),
          _MiuiPermissionCheckRow(
            title: 'Mulai Otomatis',
            subtitle: 'Izinkan TERRA aktif otomatis di latar',
            granted: autostartGranted,
            canManualToggle: !autostartAutoDetected,
            onConfigure: onOpenAutostart,
            onManualToggle: onToggleAutostartConfirmed,
          ),
          Divider(
            height: 1,
            thickness: 1,
            color: palette.warning.withValues(alpha: 0.22),
          ),
          _MiuiPermissionCheckRow(
            title: 'Pop-Up & Layar Kunci',
            subtitle: 'Izinkan pop-up latar & tampil di layar kunci',
            granted: popupGranted,
            canManualToggle: !popupAutoDetected,
            onConfigure: onOpenPopupPermissions,
            onManualToggle: onTogglePopupConfirmed,
          ),
        ],
      ),
    );
  }
}

class _MiuiPermissionCheckRow extends StatelessWidget {
  const _MiuiPermissionCheckRow({
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.canManualToggle,
    required this.onConfigure,
    this.onManualToggle,
  });

  final String title;
  final String subtitle;
  final bool granted;
  final bool canManualToggle;
  final VoidCallback onConfigure;
  final ValueChanged<bool>? onManualToggle;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final checkIcon = Icon(
      granted ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
      size: 19,
      color: granted ? palette.safeText : palette.warningText,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          if (canManualToggle && onManualToggle != null)
            InkWell(
              onTap: () => onManualToggle!(!granted),
              borderRadius: BorderRadius.circular(999),
              child: Semantics(
                button: true,
                checked: granted,
                label: 'Tandai $title sudah aktif',
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: checkIcon,
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(4),
              child: checkIcon,
            ),
          const SizedBox(width: 6),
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
                  style: TerraTypography.caption(
                    palette.textSecondary,
                    size: 11,
                  ),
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
                size: 11,
                weight: FontWeight.w700,
              ),
            )
          else
            OutlinedButton(
              onPressed: onConfigure,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(60, 44),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                foregroundColor: palette.textPrimary,
                backgroundColor: palette.surface,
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
