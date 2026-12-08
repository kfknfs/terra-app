import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/threshold_config.dart';
import '../../../core/motion/terra_motion.dart';
import '../../../core/theme/terra_palette.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../core/utils/number_format.dart';
import '../../../core/widgets/terra_user_avatar.dart';
import '../../ai_agent/providers/ai_agent_providers.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/providers/auth_providers.dart';
import '../../dashboard/presentation/dashboard_style.dart';
import '../../dashboard/presentation/widgets/dashboard_card.dart';
import '../../dashboard/presentation/widgets/dashboard_header.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../../notifications/domain/background_monitor_gateway.dart';
import '../../notifications/providers/notification_providers.dart';
import '../../updater/presentation/app_update_dialog.dart';
import '../../updater/providers/app_update_providers.dart';
import '../domain/app_changelog.dart';

/// Halaman Tentang: identitas aplikasi, profil, pembaruan, changelog, tema,
/// referensi, tim pengembang, dan tombol keluar.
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
    final condition = ref.watch(
      dashboardViewModelProvider.select((state) => state.condition),
    );
    final themeMode = ref.watch(themeModeProvider);
    final monitorStatus = ref.watch(backgroundMonitorStatusProvider);
    final updateState = ref.watch(appUpdateControllerProvider);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: dashboardPageGradient(palette, condition),
      ),
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            DashboardHeader(user: widget.user, condition: condition),
            const SizedBox(height: 18),
            _BrandCard(palette: palette),
            const SizedBox(height: 12),
            _ProfileCard(user: widget.user),
            const SizedBox(height: 12),
            _AppearanceCard(themeMode: themeMode),
            const SizedBox(height: 12),
            if (monitorStatus.isSupported) ...[
              _BackgroundAlertCard(status: monitorStatus),
              const SizedBox(height: 12),
            ],
            _AppUpdateCard(state: updateState),
            const SizedBox(height: 12),
            const _ChangelogCard(),
            const SizedBox(height: 12),
            const _CalibrationThresholdCard(),
            const SizedBox(height: 12),
            const _ReferenceCard(),
            const SizedBox(height: 12),
            const _TeamCard(),
            const SizedBox(height: 14),
            _SignOutButton(
              isLoading: _isSigningOut,
              onPressed: _signOut,
            ),
            const SizedBox(height: 14),
            Text(
              'POLINES · D3 Teknik Informatika · Praktikum IoT Semester 3\n'
              'Dosen: Liliek Triyono, S.T., M.Kom.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
                height: 1.5,
                color: palette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    if (_isSigningOut) {
      return;
    }
    setState(() => _isSigningOut = true);
    try {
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

class _BrandCard extends StatelessWidget {
  const _BrandCard({required this.palette});

  final TerraPalette palette;

  @override
  Widget build(BuildContext context) {
    final dark = palette.brightness == Brightness.dark;
    final accent = palette.accent;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              accent.withValues(alpha: dark ? 0.62 : 0.55),
              palette.surface,
            ),
            Color.alphaBlend(
              accent.withValues(alpha: dark ? 0.24 : 0.26),
              palette.surface,
            ),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.30)),
      ),
      child: Column(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: 0.35),
                  blurRadius: 22,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.asset(
                'assets/images/terra_logo_badge.png',
                width: 66,
                height: 66,
                cacheWidth: 192,
                cacheHeight: 192,
                gaplessPlayback: true,
                fit: BoxFit.cover,
                filterQuality: FilterQuality.high,
                semanticLabel: 'Logo TERRA',
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'TERRA',
            style: TextStyle(
              fontSize: 28,
              height: 1,
              fontWeight: FontWeight.w800,
              letterSpacing: 4,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tracking Earth Risk & Real-time Alert',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: const [
              _BrandChip(label: AppVersionMeta.displayVersion),
              _BrandChip(label: 'Flutter 3.x'),
              _BrandChip(label: 'Firebase RTDB'),
            ],
          ),
        ],
      ),
    );
  }
}

class _BrandChip extends StatelessWidget {
  const _BrandChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: palette.dashboard.chipSurface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: palette.dashboard.chipBorder.withValues(alpha: 0.75),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          height: 1,
          fontWeight: FontWeight.w600,
          color: palette.textSecondary,
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return DashboardCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          TerraUserAvatar(user: user, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.namaTampilan,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.2,
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Masuk dengan akun Google',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.2,
                    color: palette.textMuted,
                  ),
                ),
                if (user.email.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    user.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      height: 1.2,
                      color: palette.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AppearanceCard extends ConsumerWidget {
  const _AppearanceCard({required this.themeMode});

  final ThemeMode themeMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = TerraPalette.of(context);

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardSectionHeader(
            icon: Icons.palette_outlined,
            title: 'Tampilan',
            color: palette.accent,
          ),
          const SizedBox(height: 13),
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: palette.dashboard.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: palette.dashboard.cardBorder),
            ),
            child: Row(
              children: [
                _ThemeOption(
                  mode: ThemeMode.light,
                  label: 'Terang',
                  icon: Icons.light_mode_outlined,
                  selected: themeMode == ThemeMode.light,
                ),
                _ThemeOption(
                  mode: ThemeMode.dark,
                  label: 'Gelap',
                  icon: Icons.dark_mode_outlined,
                  selected: themeMode == ThemeMode.dark,
                ),
                _ThemeOption(
                  mode: ThemeMode.system,
                  label: 'Sistem',
                  icon: Icons.desktop_windows_outlined,
                  selected: themeMode == ThemeMode.system,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Pilihan tema disimpan di perangkat. "Sistem" mengikuti '
            'pengaturan ponsel.',
            style: TextStyle(
              fontSize: 11,
              height: 1.45,
              color: palette.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeOption extends ConsumerWidget {
  const _ThemeOption({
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
    final onAccent = Theme.of(context).colorScheme.onPrimary;
    final color = selected ? onAccent : palette.textMuted;

    return Expanded(
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: () => ref.read(themeModeProvider.notifier).setMode(mode),
          borderRadius: BorderRadius.circular(10),
          child: AnimatedContainer(
            duration: TerraMotion.duration(context, TerraMotion.fast),
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: selected ? palette.accent : null,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 16, color: color),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                      color: color,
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

class _BackgroundAlertCard extends ConsumerStatefulWidget {
  const _BackgroundAlertCard({required this.status});

  final BackgroundMonitorStatus status;

  @override
  ConsumerState<_BackgroundAlertCard> createState() =>
      _BackgroundAlertCardState();
}

class _BackgroundAlertCardState extends ConsumerState<_BackgroundAlertCard>
    with WidgetsBindingObserver {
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
        ? ('Nonaktif', palette.textMuted, colors.surfaceMuted)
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
    ];

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DashboardIconBadge(
                icon: Icons.notifications_active_outlined,
                color: palette.accent,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Pemantauan Latar Belakang',
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: pillSurface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: pillColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  pillLabel,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1,
                    fontWeight: FontWeight.w700,
                    color: pillColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.cardBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pantau saat aplikasi ditutup',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.25,
                          fontWeight: FontWeight.w700,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        status.monitorEnabled
                            ? (status.isRunning
                                  ? 'Layanan latar aktif memantau Node-01.'
                                  : 'Siap memantau saat aplikasi di latar.')
                            : 'Aktifkan untuk menerima alarm BAHAYA di latar.',
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.35,
                          color: palette.textMuted,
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
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.cardBorder),
            ),
            child: Column(
              children: [
                for (var i = 0; i < permissionItems.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      thickness: 1,
                      color: colors.cardBorder,
                    ),
                  _PermissionCheckRow(
                    title: permissionItems[i].title,
                    subtitle: permissionItems[i].subtitle,
                    granted: permissionItems[i].granted,
                    onConfigure: () {
                      unawaited(permissionItems[i].onConfigure());
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Tetap aktif saat TERRA ditutup dari Recent Apps (di Xiaomi/MIUI, '
            'aktifkan juga Mulai Otomatis). Jika dihentikan lewat Force Stop '
            'di Pengaturan Android, layanan baru berjalan lagi saat aplikasi '
            'dibuka.',
            style: TextStyle(
              fontSize: 11,
              height: 1.45,
              color: palette.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _PermissionCheckRow extends StatelessWidget {
  const _PermissionCheckRow({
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
    final colors = palette.dashboard;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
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
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.25,
                    fontWeight: FontWeight.w600,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.35,
                    color: palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (granted)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: colors.safeSoft,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: palette.safeText.withValues(alpha: 0.28),
                ),
              ),
              child: Text(
                'Aktif',
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: palette.safeText,
                ),
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 64, minHeight: 44),
              child: Material(
                color: palette.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  onTap: onConfigure,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: palette.accent.withValues(alpha: 0.35),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'Atur',
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1,
                        fontWeight: FontWeight.w700,
                        color: palette.accent,
                      ),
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

class _AppUpdateCard extends ConsumerStatefulWidget {
  const _AppUpdateCard({required this.state});

  final AppUpdateState state;

  @override
  ConsumerState<_AppUpdateCard> createState() => _AppUpdateCardState();
}

class _AppUpdateCardState extends ConsumerState<_AppUpdateCard>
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
            palette.accent,
            palette.accent.withValues(alpha: 0.12),
          ),
          AppUpdatePhase.downloading => (
            'Mengunduh',
            palette.accent,
            palette.accent.withValues(alpha: 0.12),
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
          _ => ('Siap', palette.textMuted, colors.surfaceMuted),
        };

    final subtitle = switch (state.phase) {
      AppUpdatePhase.checking => 'Memeriksa versi terbaru di server TERRA...',
      AppUpdatePhase.upToDate =>
        'Kamu sudah menggunakan versi TERRA terbaru.',
      AppUpdatePhase.error when state.errorMessage != null =>
        state.errorMessage!,
      _ when hasUpdate =>
        'Pembaruan ${update!.normalizedVersionLabel} (Build ${update.buildNumber}) siap dipasang.',
      _ => 'Cek rilis baru langsung dari dalam aplikasi via Firebase RTDB.',
    };

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DashboardIconBadge(
                icon: Icons.system_update_rounded,
                color: palette.accent,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Pembaruan Aplikasi',
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 15,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: pillSurface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: pillColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  pillLabel,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1,
                    fontWeight: FontWeight.w700,
                    color: pillColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Versi terpasang: ${state.installed.displayVersion} '
                  '(Build ${state.installed.buildNumber})',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: palette.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.4,
                    color: state.phase == AppUpdatePhase.error
                        ? palette.dangerText
                        : palette.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          TerraTapScale(
            enabled: state.phase != AppUpdatePhase.checking &&
                state.phase != AppUpdatePhase.downloading,
            child: SizedBox(
              width: double.infinity,
              height: 44,
              child: FilledButton.icon(
                onPressed: state.phase == AppUpdatePhase.checking ||
                        state.phase == AppUpdatePhase.downloading
                    ? null
                    : () {
                        if (hasUpdate) {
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
                        } else {
                          unawaited(
                            ref
                                .read(appUpdateControllerProvider.notifier)
                                .checkForUpdate(silent: false),
                          );
                        }
                      },
                style: FilledButton.styleFrom(
                  backgroundColor: hasUpdate
                      ? palette.accent
                      : palette.accent.withValues(alpha: 0.14),
                  foregroundColor: hasUpdate
                      ? Theme.of(context).colorScheme.onPrimary
                      : palette.accent,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: Icon(
                  hasUpdate
                      ? Icons.download_rounded
                      : Icons.refresh_rounded,
                  size: 18,
                ),
                label: Text(
                  hasUpdate ? 'Lihat & Pasang Pembaruan' : 'Periksa Pembaruan',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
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

class _ChangelogCard extends StatefulWidget {
  const _ChangelogCard();

  @override
  State<_ChangelogCard> createState() => _ChangelogCardState();
}

class _ChangelogCardState extends State<_ChangelogCard> {
  bool _showHistory = false;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final visibleReleases = _showHistory
        ? terraChangelogReleases
        : terraChangelogReleases.take(1).toList(growable: false);

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardSectionHeader(
            icon: Icons.history_edu_rounded,
            title: 'Catatan Rilis',
            badge: 'Changelog',
            color: palette.accent,
          ),
          const SizedBox(height: 12),
          AnimatedSize(
            duration: TerraMotion.duration(context, TerraMotion.medium),
            curve: TerraMotion.curveOut,
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < visibleReleases.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _ChangelogReleaseTile(
                    release: visibleReleases[i],
                    isCurrent: i == 0,
                  ),
                ],
              ],
            ),
          ),
          if (terraChangelogReleases.length > 1) ...[
            const SizedBox(height: 8),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: () => setState(() => _showHistory = !_showHistory),
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colors.cardBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _showHistory
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: palette.accent,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          _showHistory
                              ? 'Sembunyikan rilis sebelumnya'
                              : 'Lihat riwayat rilis sebelumnya',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: palette.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChangelogReleaseTile extends StatelessWidget {
  const _ChangelogReleaseTile({
    required this.release,
    required this.isCurrent,
  });

  final ChangelogRelease release;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isCurrent
              ? palette.accent.withValues(alpha: 0.28)
              : colors.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isCurrent
                      ? palette.accent.withValues(alpha: 0.14)
                      : colors.chipSurface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isCurrent
                        ? palette.accent.withValues(alpha: 0.32)
                        : colors.chipBorder,
                  ),
                ),
                child: Text(
                  release.version,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: isCurrent ? palette.accent : palette.textSecondary,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                release.dateLabel,
                style: TextStyle(fontSize: 10.5, color: palette.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            release.title,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.3,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < release.changes.length; i++) ...[
            if (i > 0) const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '\u2022',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: palette.accent,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    release.changes[i],
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.38,
                      color: palette.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CalibrationThresholdCard extends StatelessWidget {
  const _CalibrationThresholdCard();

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

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardSectionHeader(
            icon: Icons.tune_rounded,
            title: 'Ambang Kalibrasi ML ESP32',
            color: palette.accent,
          ),
          const SizedBox(height: 10),
          Text(
            'Referensi batas keputusan firmware ESP32 dari kalibrasi akuarium '
            '10 sesi (status UI tetap passthrough langsung dari node).',
            style: TextStyle(
              fontSize: 11.5,
              height: 1.45,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) ...[
                    const SizedBox(height: 8),
                    Divider(height: 1, color: palette.line),
                    const SizedBox(height: 8),
                  ],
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
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Padding(
                    padding: const EdgeInsets.only(left: 15),
                    child: Text(
                      items[i].value,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.4,
                        color: palette.textSecondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReferenceCard extends StatelessWidget {
  const _ReferenceCard();

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardSectionHeader(
            icon: Icons.menu_book_outlined,
            title: 'Referensi Jurnal Utama',
            color: palette.accent,
          ),
          const SizedBox(height: 12),
          Text(
            'Amirthavarshini, R., Shamil, A. I. M., Raaj, P. S. A., & '
            'Kanimozhi, G. (2026). Harnessing LoRa for real-time landslide '
            'monitoring and early alerts in Kerala\'s terrain. Geoscience '
            'Frontiers, 17, 102242.',
            style: TextStyle(
              fontSize: 12,
              height: 1.55,
              color: palette.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
            decoration: BoxDecoration(
              color: palette.accent.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: palette.accent.withValues(alpha: 0.24)),
            ),
            child: Text(
              'DOI 10.1016/j.gsf.2025.102242 · Q1 · Open Access',
              style: TextStyle(
                fontSize: 10.5,
                height: 1.2,
                fontWeight: FontWeight.w600,
                color: palette.accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TeamCard extends StatelessWidget {
  const _TeamCard();

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final members = [
      _member('Jizdan Yuflikh R.', 'Ketua / Firmware', palette.accent),
      _member('Haqqi Raya S.', 'Hardware / Liaison', palette.safe),
      _member('Kafka Nafisa', 'Flutter Mobile', colors.chartVibration),
      _member('Anisa Aulia', 'Geoteknik / QA', palette.warning),
      _member(
        'Nazriel Farras K.P.S',
        'Mekanikal / Media',
        colors.chartMoisture,
      ),
      _member('Raffael Deannova I.F', 'QoS / ML', palette.danger),
    ];

    return DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashboardSectionHeader(
            icon: Icons.groups_outlined,
            title: 'Tim Pengembang · IK-2B',
            color: palette.accent,
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < members.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _MemberRow(member: members[i]),
          ],
        ],
      ),
    );
  }

  _TeamMember _member(String name, String role, Color color) {
    return _TeamMember(name: name, role: role, color: color);
  }
}

class _TeamMember {
  const _TeamMember({
    required this.name,
    required this.role,
    required this.color,
  });

  final String name;
  final String role;
  final Color color;
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member});

  final _TeamMember member;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final color = member.color;

    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color.withValues(alpha: 0.14),
            border: Border.all(color: color.withValues(alpha: 0.45)),
          ),
          child: Text(
            formatInitial(member.name),
            style: TextStyle(
              fontSize: 14,
              height: 1,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                member.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                member.role,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  height: 1.2,
                  color: palette.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SignOutButton extends StatelessWidget {
  const _SignOutButton({required this.onPressed, this.isLoading = false});

  final VoidCallback onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return SizedBox(
      width: double.infinity,
      height: 48,
      child: OutlinedButton.icon(
        onPressed: isLoading ? null : onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: palette.danger,
          backgroundColor: palette.danger.withValues(alpha: 0.08),
          side: BorderSide(color: palette.danger.withValues(alpha: 0.55)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: isLoading
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: palette.danger,
                ),
              )
            : const Icon(Icons.logout_rounded, size: 18),
        label: const Text(
          'Keluar',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}
