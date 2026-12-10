import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/terra_palette.dart';
import '../../../core/theme/terra_typography.dart';
import '../../../core/utils/number_format.dart';
import '../../dashboard/domain/terra_status.dart';
import '../../dashboard/presentation/dashboard_style.dart';
import '../domain/status_alert_tracker.dart';
import '../providers/notification_providers.dart';

/// Dialog peringatan tengah layar saat status node berada di WASPADA/BAHAYA.
///
/// Kontras tinggi tanpa gradient halo kabur agar CTA utama (`Saya Mengerti`)
/// selalu tampil langsung di atas lipatan pada layar 360x640, sambil menjaga
/// indikator transisi status dan warna LED/buzzer perangkat secara akurat.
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

    final beaconBg = isDanger ? palette.danger : const Color(0xFFF59E0B);
    final beaconFg = isDanger ? palette.onDangerSolid : palette.onWarningSolid;
    final metricColor = isDanger ? palette.dangerText : palette.warningText;
    final ctaBg = isDanger ? palette.danger : palette.ctaBackground;
    final ctaFg = isDanger ? palette.onDangerSolid : palette.ctaForeground;

    final badgeStyle = TerraTypography.monoLabel(
      beaconFg,
      size: 10.5,
      weight: FontWeight.w700,
    );

    final previousStatus = alert.previousStatus;
    final transitionChildren = previousStatus != null
        ? <Widget>[
            Text(
              isDanger
                  ? 'PERINGATAN DARURAT · ${previousStatus.label}'
                  : 'PERUBAHAN STATUS · ${previousStatus.label}',
              style: badgeStyle,
            ),
            Icon(Icons.arrow_forward_rounded, size: 12.5, color: beaconFg),
            Text(alert.currentStatus.label, style: badgeStyle),
          ]
        : <Widget>[
            Text(
              isDanger
                  ? 'PERINGATAN DARURAT · STATUS AKTIF'
                  : 'PERINGATAN AKTIF · WASPADA',
              style: badgeStyle,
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
        : metricColor;
    final buzzerDotColor = alert.buzzerActive == false
        ? palette.dashboard.ledOff
        : metricColor;

    void dismissDialog() {
      if (widget.alertOverride == null) {
        final bgGateway = ref.read(backgroundMonitorGatewayProvider);
        if (isDanger) {
          unawaited(bgGateway.acknowledgeActiveDanger());
        } else if (alert.currentStatus == TerraStatus.waspada) {
          unawaited(bgGateway.acknowledgeActiveWarning());
        }
      }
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
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.55 : 0.20),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: AnimatedContainer(
                duration: stateDuration,
                curve: Curves.easeOutCubic,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: palette.line),
                ),
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(height: 4, color: beaconBg),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: beaconBg,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 4,
                                runSpacing: 2,
                                children: transitionChildren,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              titleText,
                              textAlign: TextAlign.center,
                              style: TerraTypography.title(
                                palette.textPrimary,
                                size: 22,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              directiveText,
                              textAlign: TextAlign.center,
                              style: TerraTypography.body(
                                palette.textSecondary,
                                size: 13.5,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Container(
                              decoration: BoxDecoration(
                                color: palette.surfaceAlt,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: palette.line),
                              ),
                              child: IntrinsicHeight(
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _AlarmMetricCell(
                                        label: 'Kemiringan',
                                        value: alert.effectiveTiltText,
                                        valueColor: metricColor,
                                      ),
                                    ),
                                    VerticalDivider(
                                      width: 1,
                                      thickness: 1,
                                      color: palette.line,
                                    ),
                                    Expanded(
                                      child: _AlarmMetricCell(
                                        label: 'Kadar Air',
                                        value: alert.moistureText,
                                        valueColor: metricColor,
                                      ),
                                    ),
                                    VerticalDivider(
                                      width: 1,
                                      thickness: 1,
                                      color: palette.line,
                                    ),
                                    Expanded(
                                      child: _AlarmMetricCell(
                                        label: 'Getaran',
                                        value: alert.vibrationText,
                                        valueColor: metricColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 12,
                              runSpacing: 6,
                              children: [
                                if (alert.ledLabel != null)
                                  _InlineDotMeta(
                                    label: alert.ledLabel!,
                                    dotColor: ledDotColor,
                                    palette: palette,
                                  ),
                                if (alert.buzzerLabel != null)
                                  _InlineDotMeta(
                                    label: alert.buzzerLabel!,
                                    dotColor: buzzerDotColor,
                                    palette: palette,
                                  ),
                                Text(
                                  timeLabel,
                                  style: TerraTypography.monoLabel(
                                    palette.textMuted,
                                    size: 10.5,
                                    weight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton(
                                onPressed: dismissDialog,
                                style: FilledButton.styleFrom(
                                  backgroundColor: ctaBg,
                                  foregroundColor: ctaFg,
                                  minimumSize: const Size.fromHeight(48),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: Text(
                                  'Saya Mengerti',
                                  maxLines: 1,
                                  style: TerraTypography.bodyStrong(
                                    ctaFg,
                                    size: 14.5,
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
                                    side: BorderSide(color: palette.line),
                                    minimumSize: const Size.fromHeight(46),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  child: Text(
                                    'Buka Dashboard',
                                    maxLines: 1,
                                    style: TerraTypography.bodyStrong(
                                      palette.textPrimary,
                                      size: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Text(
                              'Tutup setelah memastikan kondisi aman. Alarm '
                              'tetap siaga di latar jika status berbahaya.',
                              textAlign: TextAlign.center,
                              style: TerraTypography.caption(
                                palette.textMuted,
                                size: 11.5,
                              ),
                            ),
                          ],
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

class _AlarmMetricCell extends StatelessWidget {
  const _AlarmMetricCell({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TerraTypography.caption(palette.textMuted, size: 10.5),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TerraTypography.monoBody(
              valueColor,
              size: 14,
              weight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _InlineDotMeta extends StatelessWidget {
  const _InlineDotMeta({
    required this.label,
    required this.dotColor,
    required this.palette,
  });

  final String label;
  final Color dotColor;
  final TerraPalette palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6.5,
          height: 6.5,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TerraTypography.monoLabel(
            palette.textSecondary,
            size: 11,
            weight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
