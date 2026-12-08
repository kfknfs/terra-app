import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/terra_palette.dart';
import '../../../core/utils/number_format.dart';
import '../../dashboard/domain/terra_status.dart';
import '../../dashboard/presentation/dashboard_style.dart';
import '../domain/status_alert_tracker.dart';
import '../providers/notification_providers.dart';

/// Dialog peringatan tengah layar saat status node berada di WASPADA/BAHAYA.
///
/// Jika [alertOverride] bernilai null, dialog membaca [activeAlarmAlertProvider]
/// secara reaktif agar eskalasi `WASPADA` ke `BAHAYA` maupun pembaruan sensor
/// langsung memperbarui isi dialog tunggal di tempat tanpa menumpuk modal baru.
class StatusAlarmDialog extends ConsumerStatefulWidget {
  const StatusAlarmDialog({
    super.key,
    this.alertOverride,
    required this.isOnDashboard,
    this.onOpenDashboard,
  });

  final StatusAlertNotification? alertOverride;
  final bool isOnDashboard;
  final VoidCallback? onOpenDashboard;

  @override
  ConsumerState<StatusAlarmDialog> createState() => _StatusAlarmDialogState();
}

class _StatusAlarmDialogState extends ConsumerState<StatusAlarmDialog> {
  StatusAlertNotification? _lastAlert;

  @override
  Widget build(BuildContext context) {
    final liveAlert =
        widget.alertOverride ?? ref.watch(activeAlarmAlertProvider);
    if (liveAlert != null) {
      _lastAlert = liveAlert;
    }

    final alert = liveAlert ?? _lastAlert;
    if (alert == null) {
      return const SizedBox.shrink();
    }

    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;
    final isDanger = alert.currentStatus == TerraStatus.bahaya;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final stateDuration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    // Warna teks & isi CTA memakai token kontras >= 4.5:1 di tema terang/gelap.
    final solidColor = isDanger
        ? TerraPalette.light.dangerText
        : TerraPalette.light.warningText;
    final accentColor = isDanger
        ? (isDark ? palette.danger : TerraPalette.light.dangerText)
        : (isDark ? palette.warning : TerraPalette.light.warningText);
    final softSurface = isDanger
        ? palette.dashboard.dangerSoft
        : palette.dashboard.warningSoft;
    final pillTextColor = isDark
        ? Color.lerp(accentColor, Colors.white, 0.35)!
        : solidColor;
    final cardWash = Color.alphaBlend(
      accentColor.withValues(alpha: isDark ? 0.12 : 0.08),
      palette.surface,
    );

    const pillTextBaseStyle = TextStyle(
      fontSize: 10.5,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.4,
    );
    final pillTextStyle = pillTextBaseStyle.copyWith(color: pillTextColor);

    final previousStatus = alert.previousStatus;
    final transitionChildren = previousStatus != null
        ? <Widget>[
            Text(
              isDanger
                  ? 'PERINGATAN DARURAT · ${previousStatus.label}'
                  : 'PERUBAHAN STATUS · ${previousStatus.label}',
              style: pillTextStyle,
            ),
            Icon(
              Icons.arrow_forward_rounded,
              size: 12.5,
              color: pillTextColor,
            ),
            Text(alert.currentStatus.label, style: pillTextStyle),
          ]
        : <Widget>[
            Text(
              isDanger
                  ? 'PERINGATAN DARURAT · STATUS AKTIF'
                  : 'PERINGATAN AKTIF · WASPADA',
              style: pillTextStyle,
            ),
          ];

    final titleText = isDanger ? 'Status BAHAYA' : 'Status WASPADA';
    final directiveText = isDanger
        ? 'Segera jauhi area lereng dan pastikan warga menjauh dari zona rawan.'
        : 'Terdeteksi tanda perubahan pada lereng Node-01. Pantau kondisi dan bersiap evakuasi.';

    final timeLabel = alert.triggeredAt != null
        ? 'Node-01 · ${formatClock(alert.triggeredAt)}'
        : 'Node-01 · baru saja';

    final ledDotColor = alert.ledState != null
        ? dashboardLedColor(palette, alert.ledState)
        : accentColor;
    final buzzerDotColor = alert.buzzerActive == false
        ? palette.dashboard.ledOff
        : accentColor;

    void dismissDialog() {
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      } else if (widget.alertOverride == null) {
        ref.read(activeAlarmAlertProvider.notifier).dismiss();
      }
    }

    void openDashboardAndDismiss() {
      widget.onOpenDashboard?.call();
      dismissDialog();
    }

    return PopScope(
      canPop: false,
      child: Semantics(
        liveRegion: true,
        namesRoute: true,
        label: '$titleText. $directiveText',
        child: Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.55 : 0.22),
                    blurRadius: 28,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              child: AnimatedContainer(
                duration: stateDuration,
                curve: Curves.easeOutCubic,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0, 0.34, 1],
                    colors: [cardWash, palette.surface, palette.surface],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: accentColor.withValues(alpha: isDark ? 0.48 : 0.35),
                    width: 1.2,
                  ),
                ),
                child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _StatusOrb(
                      duration: stateDuration,
                      isDanger: isDanger,
                      accentColor: accentColor,
                      solidColor: solidColor,
                      haloFill: isDark
                          ? accentColor.withValues(alpha: 0.14)
                          : softSurface,
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? accentColor.withValues(alpha: 0.14)
                            : softSurface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: accentColor.withValues(alpha: 0.32),
                        ),
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        runSpacing: 2,
                        children: transitionChildren,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      titleText,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      directiveText,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.4,
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _SensorMetricChip(
                            label: 'Kemiringan',
                            value: alert.effectiveTiltText,
                            palette: palette,
                            valueColor: accentColor,
                            backgroundColor: isDark
                                ? palette.dashboard.cardInner
                                : softSurface,
                            borderColor: isDark
                                ? palette.line
                                : accentColor.withValues(alpha: 0.22),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SensorMetricChip(
                            label: 'Kelembapan',
                            value: alert.moistureText,
                            palette: palette,
                            valueColor: accentColor,
                            backgroundColor: isDark
                                ? palette.dashboard.cardInner
                                : softSurface,
                            borderColor: isDark
                                ? palette.line
                                : accentColor.withValues(alpha: 0.22),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SensorMetricChip(
                            label: 'Getaran',
                            value: alert.vibrationText,
                            palette: palette,
                            valueColor: accentColor,
                            backgroundColor: isDark
                                ? palette.dashboard.cardInner
                                : softSurface,
                            borderColor: isDark
                                ? palette.line
                                : accentColor.withValues(alpha: 0.22),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (alert.ledLabel != null)
                          _MetaPill(
                            label: alert.ledLabel!,
                            dotColor: ledDotColor,
                            palette: palette,
                          ),
                        if (alert.buzzerLabel != null)
                          _MetaPill(
                            label: alert.buzzerLabel!,
                            dotColor: buzzerDotColor,
                            palette: palette,
                          ),
                        _MetaPill(label: timeLabel, palette: palette),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: dismissDialog,
                        style: FilledButton.styleFrom(
                          backgroundColor: solidColor,
                          foregroundColor: Colors.white,
                          minimumSize: const Size.fromHeight(50),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Saya Mengerti',
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (!widget.isOnDashboard) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          onPressed: openDashboardAndDismiss,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: palette.textPrimary,
                            side: BorderSide(
                              color: isDark
                                  ? Colors.white.withValues(alpha: 0.24)
                                  : palette.textPrimary.withValues(alpha: 0.24),
                            ),
                            minimumSize: const Size.fromHeight(48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 13,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Buka Dashboard',
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      'Notifikasi sistem tetap tersimpan di bilah status Android.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        height: 1.35,
                        color: palette.textMuted,
                      ),
                    ),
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
}

class _StatusOrb extends StatelessWidget {
  const _StatusOrb({
    required this.duration,
    required this.isDanger,
    required this.accentColor,
    required this.solidColor,
    required this.haloFill,
  });

  final Duration duration;
  final bool isDanger;
  final Color accentColor;
  final Color solidColor;
  final Color haloFill;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: duration,
      curve: Curves.easeOutCubic,
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: haloFill,
        shape: BoxShape.circle,
        border: Border.all(color: accentColor.withValues(alpha: 0.35)),
      ),
      alignment: Alignment.center,
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOutCubic,
        width: 46,
        height: 46,
        decoration: BoxDecoration(color: solidColor, shape: BoxShape.circle),
        alignment: Alignment.center,
        child: Icon(
          isDanger ? Icons.error_outline_rounded : Icons.warning_amber_rounded,
          color: Colors.white,
          size: 24,
        ),
      ),
    );
  }
}

class _SensorMetricChip extends StatelessWidget {
  const _SensorMetricChip({
    required this.label,
    required this.value,
    required this.palette,
    required this.valueColor,
    required this.backgroundColor,
    required this.borderColor,
  });

  final String label;
  final String value;
  final TerraPalette palette;
  final Color valueColor;
  final Color backgroundColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: palette.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: valueColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.label, required this.palette, this.dotColor});

  final String label;
  final TerraPalette palette;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    final isDark = palette.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isDark
            ? palette.dashboard.cardInner
            : palette.dashboard.surfaceMuted,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dotColor != null) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: dotColor != null
                    ? palette.textPrimary
                    : palette.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
