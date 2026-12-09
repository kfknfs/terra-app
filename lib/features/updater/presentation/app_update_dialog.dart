import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/motion/terra_motion.dart';
import '../../../core/theme/terra_palette.dart';
import '../../../core/theme/terra_typography.dart';
import '../domain/app_update_info.dart';
import '../providers/app_update_providers.dart';

/// Dialog pembaruan aplikasi TERRA bergaya instrumen Carbon Obsidian / Field Paper.
class AppUpdateDialog extends ConsumerStatefulWidget {
  const AppUpdateDialog({
    super.key,
    this.overrideState,
  });

  final AppUpdateState? overrideState;

  @override
  ConsumerState<AppUpdateDialog> createState() => _AppUpdateDialogState();
}

class _AppUpdateDialogState extends ConsumerState<AppUpdateDialog>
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
    if (state == AppLifecycleState.resumed &&
        mounted &&
        widget.overrideState == null) {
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
    final watched = ref.watch(appUpdateControllerProvider);
    final AppUpdateState state = widget.overrideState ?? watched;
    final update = state.availableUpdate;
    if (update == null) {
      return const SizedBox.shrink();
    }

    final force = state.isForceUpdate;
    final controller = ref.read(appUpdateControllerProvider.notifier);

    return PopScope(
      canPop: !force && state.phase != AppUpdatePhase.downloading,
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: palette.line),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: palette.brightness == Brightness.dark ? 0.55 : 0.16,
                  ),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.system_update_rounded,
                      size: 22,
                      color: palette.textPrimary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            force
                                ? 'Pembaruan Wajib TERRA'
                                : 'Pembaruan TERRA Tersedia',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TerraTypography.title(
                              palette.textPrimary,
                              size: 16.5,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${state.installed.displayVersion} -> '
                            '${update.normalizedVersionLabel} '
                            '(Build ${update.buildNumber})',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TerraTypography.monoLabel(
                              palette.textSecondary,
                              size: 11.5,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _ReleaseNotesBox(update: update, palette: palette),
                if (state.phase == AppUpdatePhase.downloading) ...[
                  const SizedBox(height: 14),
                  _DownloadProgressSection(state: state, palette: palette),
                ] else if (state.phase == AppUpdatePhase.permissionRequired) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.warningSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: palette.warningText.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      'Aktifkan izin "Instal aplikasi yang tidak dikenal" untuk TERRA agar pemasangan pembaruan dapat dilanjutkan.',
                      style: TerraTypography.body(palette.textPrimary, size: 12),
                    ),
                  ),
                ] else if (state.phase == AppUpdatePhase.installing) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Membuka pemasang paket Android...',
                          style: TerraTypography.caption(
                            palette.textSecondary,
                            size: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ] else if (state.phase == AppUpdatePhase.error &&
                    state.errorMessage != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colors.dangerSoft,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: palette.danger.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      state.errorMessage!,
                      style: TerraTypography.body(palette.dangerText, size: 12),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                _ActionButtons(
                  state: state,
                  force: force,
                  palette: palette,
                  onDownload: () => unawaited(controller.startDownloadAndInstall()),
                  onOpenPermission: () =>
                      unawaited(controller.openInstallPermissionSettings()),
                  onResumeInstall: () =>
                      unawaited(controller.resumeInstallAfterPermission()),
                  onDismiss: () {
                    controller.dismissPrompt();
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReleaseNotesBox extends StatelessWidget {
  const _ReleaseNotesBox({
    required this.update,
    required this.palette,
  });

  final AppUpdateInfo update;
  final TerraPalette palette;

  @override
  Widget build(BuildContext context) {
    final notes = update.releaseNotes.isEmpty
        ? const ['Perbaikan stabilitas, keamanan, dan pengalaman pengguna.']
        : update.releaseNotes;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Yang baru di ${update.normalizedVersionLabel}:',
            style: TerraTypography.monoLabel(
              palette.textSecondary,
              size: 11,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < notes.length; i++) ...[
            if (i > 0) const SizedBox(height: 5),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '\u2022',
                  style: TerraTypography.bodyStrong(
                    palette.textMuted,
                    size: 12,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    notes[i],
                    style: TerraTypography.body(palette.textPrimary, size: 12.5),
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

class _DownloadProgressSection extends StatelessWidget {
  const _DownloadProgressSection({
    required this.state,
    required this.palette,
  });

  final AppUpdateState state;
  final TerraPalette palette;

  String _formatMb(int bytes) =>
      '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

  @override
  Widget build(BuildContext context) {
    final pct = state.progress != null
        ? '${(state.progress! * 100).round()}%'
        : 'Mengunduh...';
    final sizeText = state.totalBytes != null
        ? '${_formatMb(state.receivedBytes)} / ${_formatMb(state.totalBytes!)}'
        : _formatMb(state.receivedBytes);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Mengunduh pembaruan ($pct)',
              style: TerraTypography.caption(palette.textPrimary, size: 12),
            ),
            Text(
              sizeText,
              style: TerraTypography.monoLabel(
                palette.textMuted,
                size: 11,
                weight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: state.progress,
            minHeight: 6,
            backgroundColor: palette.surfaceAlt,
            valueColor: AlwaysStoppedAnimation<Color>(palette.textPrimary),
          ),
        ),
      ],
    );
  }
}

class _ActionButtons extends StatelessWidget {
  const _ActionButtons({
    required this.state,
    required this.force,
    required this.palette,
    required this.onDownload,
    required this.onOpenPermission,
    required this.onResumeInstall,
    required this.onDismiss,
  });

  final AppUpdateState state;
  final bool force;
  final TerraPalette palette;
  final VoidCallback onDownload;
  final VoidCallback onOpenPermission;
  final VoidCallback onResumeInstall;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final isDownloading = state.phase == AppUpdatePhase.downloading;
    final isInstalling = state.phase == AppUpdatePhase.installing;
    final needPerm = state.phase == AppUpdatePhase.permissionRequired;
    final primaryLabel = switch (state.phase) {
      AppUpdatePhase.permissionRequired => 'Buka Izin Instalasi',
      AppUpdatePhase.error => 'Coba Lagi',
      AppUpdatePhase.downloading => 'Mengunduh...',
      AppUpdatePhase.installing => 'Memasang...',
      _ => 'Unduh & Pasang',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TerraTapScale(
          enabled: !isDownloading && !isInstalling,
          child: SizedBox(
            height: 46,
            child: FilledButton(
              onPressed: (isDownloading || isInstalling)
                  ? null
                  : (needPerm ? onOpenPermission : onDownload),
              style: FilledButton.styleFrom(
                backgroundColor: palette.ctaBackground,
                foregroundColor: palette.ctaForeground,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                primaryLabel,
                style: TerraTypography.bodyStrong(
                  palette.ctaForeground,
                  size: 13.5,
                ),
              ),
            ),
          ),
        ),
        if (needPerm) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 44,
            child: OutlinedButton(
              onPressed: onResumeInstall,
              style: OutlinedButton.styleFrom(
                foregroundColor: palette.textPrimary,
                side: BorderSide(color: palette.line),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Sudah Diizinkan, Pasang Sekarang',
                style: TerraTypography.caption(
                  palette.textPrimary,
                  size: 12.5,
                ).copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
        if (!force && !isDownloading && !isInstalling) ...[
          const SizedBox(height: 6),
          SizedBox(
            height: 44,
            child: TextButton(
              onPressed: onDismiss,
              style: TextButton.styleFrom(
                foregroundColor: palette.textMuted,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: Text(
                'Nanti',
                style: TerraTypography.caption(palette.textMuted, size: 13)
                    .copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
