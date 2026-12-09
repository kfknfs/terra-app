import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/motion/terra_motion.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import '../../../../core/utils/number_format.dart';
import '../../domain/dashboard_condition.dart';
import '../../domain/dashboard_view_state.dart';
import '../../domain/realtime_telemetry.dart';
import '../../domain/terra_status.dart';
import '../dashboard_style.dart';
import 'dashboard_card.dart';
import 'dashboard_status_meaning_card.dart';
import 'terra_slope_clinometer.dart';

/// Pelat kondisi utama Dashboard ber-kontras tinggi (>= 11:1) dengan Signal
/// Beacon solid dan Live Cross-Section Slope Clinometer.
class DashboardHero extends StatelessWidget {
  const DashboardHero({super.key, required this.state, this.onRetry});

  final DashboardViewState state;
  final Future<void> Function()? onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final condition = state.condition;
    final accent = condition.accent(palette);
    final isLive = condition.isLive;
    final isDark = palette.brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: isLive ? Border.all(color: palette.line) : null,
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: colors.cardShadow,
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            if (!isLive)
              Positioned.fill(
                child: CustomPaint(
                  painter: DashedRoundedBorderPainter(
                    color: palette.dashboard.dashedBorder,
                    radius: 16,
                  ),
                ),
              ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Signal Beacon Bar solid 3.5 px di tepi atas (sinyal status tanpa
                // menumpahkan warna ke belakang teks).
                AnimatedContainer(
                  duration: TerraMotion.duration(context, TerraMotion.medium),
                  curve: TerraMotion.curveOut,
                  height: 3.5,
                  width: double.infinity,
                  color: accent,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _eyebrowLabel(condition),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TerraTypography.eyebrow(
                                    palette.textMuted,
                                    size: 10.5,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Flexible(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: condition.solidBadgeBg(palette),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              condition.icon,
                                              size: 16,
                                              color: condition.solidBadgeFg(
                                                palette,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Flexible(
                                              child: Text(
                                                condition.heroTitle,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TerraTypography.monoLabel(
                                                  condition.solidBadgeFg(
                                                    palette,
                                                  ),
                                                  size: isLive ? 14 : 12.5,
                                                  weight: FontWeight.w700,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            onPressed: () =>
                                _openStatusGuideSheet(context, condition.status),
                            tooltip: 'Arti Status',
                            icon: Icon(
                              Icons.info_outline_rounded,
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
                      const SizedBox(height: 12),
                      TerraSlopeClinometer(
                        condition: condition,
                        telemetry: state.telemetry,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _description(),
                        style: TerraTypography.body(
                          palette.textPrimary,
                          size: 13.5,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Divider(height: 1, thickness: 1, color: palette.line),
                      const SizedBox(height: 10),
                      _ActuatorTelemetryStrip(
                        items: _stripItems(palette),
                        updatedLabel: _updatedMeta(),
                      ),
                      if (condition.isOffline && onRetry != null) ...[
                        const SizedBox(height: 12),
                        TerraTapScale(
                          child: SizedBox(
                            width: double.infinity,
                            height: 46,
                            child: FilledButton.icon(
                              onPressed: () => onRetry!(),
                              style: FilledButton.styleFrom(
                                backgroundColor: palette.ctaBackground,
                                foregroundColor: palette.ctaForeground,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              icon: const Icon(Icons.refresh_rounded, size: 18),
                              label: Text(
                                'Coba sambungkan lagi',
                                style: TerraTypography.bodyStrong(
                                  palette.ctaForeground,
                                  size: 13.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openStatusGuideSheet(BuildContext context, TerraStatus? activeStatus) {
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
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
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
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                DashboardStatusMeaningCard(
                  activeStatus: activeStatus,
                  framed: false,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _eyebrowLabel(DashboardCondition condition) {
    return switch (condition) {
      DashboardCondition.aman => 'STATUS LERENG',
      DashboardCondition.waspada => 'PERINGATAN DINI',
      DashboardCondition.bahaya => 'PERINGATAN DARURAT',
      DashboardCondition.dataUsang => 'PERINGATAN DATA',
      DashboardCondition.koneksiTerputus => 'STATUS SAMBUNGAN',
      DashboardCondition.menungguData => 'STATUS NODE',
    };
  }

  String _description() {
    final condition = state.condition;

    if (condition.isLive) {
      return switch (condition.status) {
        TerraStatus.aman =>
          'Lereng dalam kondisi stabil. Tidak ada tanda pergerakan yang '
              'berbahaya.',
        TerraStatus.waspada =>
          'Ada tanda perubahan pada lereng. Pantau dan siap evakuasi.',
        TerraStatus.bahaya => 'Kondisi berbahaya. Segera jauhi area lereng.',
        null => 'Menunggu status dari node.',
      };
    }

    if (condition.isStale) {
      final age = formatDurationId(state.dataAge);
      return 'Node tidak mengirim data baru selama $age. Jangan anggap lereng '
          'aman sebelum data kembali masuk.';
    }

    if (condition.isOffline) {
      if (state.displayedUpdatedAt == null) {
        return 'Ponsel tidak terhubung ke internet dan belum ada data '
            'tersimpan. Peringatan baru tidak akan diterima sampai tersambung '
            'kembali.';
      }
      final last = formatClock(state.displayedUpdatedAt);
      return 'Ponsel tidak terhubung ke internet. Menampilkan data tersimpan '
          'terakhir ($last). Peringatan baru tidak akan diterima sampai '
          'tersambung kembali.';
    }

    if (state.telemetry?.isSensorFault ?? false) {
      return 'Gangguan sensor pada node (ADXL345 dan kelembapan tanah '
          'terputus). Periksa sambungan perangkat keras.';
    }

    return 'Menghubungkan ke Firebase dan menunggu pembacaan sensor pertama '
        'dari node.';
  }

  String _updatedMeta() {
    final condition = state.condition;
    if (condition.isWaiting) {
      return 'Menunggu';
    }
    final clock = formatClock(state.displayedUpdatedAt);
    if (condition.isLive) {
      return '$clock · ${formatRelative(state.dataAge)}';
    }
    return clock == '-' ? 'Offline' : 'Terakhir $clock';
  }

  List<_StripItem> _stripItems(TerraPalette palette) {
    final condition = state.condition;
    final telemetry = state.telemetry;

    if (condition.isLive) {
      final status = condition.status;
      final effectiveLed = telemetry?.ledState ?? _defaultLedState(status);
      final ledLabel = _ledLabel(effectiveLed);
      final buzzerLabel = telemetry?.buzzerLabel ?? _defaultBuzzerLabel(status);
      final buzzerActive = telemetry?.buzzerActive;
      final isBuzzerOn = buzzerActive != null
          ? buzzerActive != 0
          : (status != null && status != TerraStatus.aman);

      return [
        _StripItem(
          label: ledLabel,
          dotColor: dashboardLedColor(palette, effectiveLed),
        ),
        _StripItem(
          label: buzzerLabel,
          dotColor: isBuzzerOn
              ? condition.accent(palette)
              : palette.dashboard.ledOff,
        ),
      ];
    }

    if (condition.isStale) {
      final status = telemetry?.status;
      return [
        if (status != null)
          _StripItem(
            label: 'Status terakhir: ${status.label}',
            dotColor: terminalStatusColor(palette, status),
          ),
      ];
    }

    if (condition.isOffline) {
      return [
        _StripItem(label: 'Mode offline', dotColor: palette.dashboard.offline),
      ];
    }

    if (telemetry?.isSensorFault ?? false) {
      return [
        _StripItem(
          label: 'Firebase: terhubung',
          dotColor: palette.dashboard.ledGreen,
        ),
        _StripItem(label: 'Sensor: gangguan', dotColor: palette.danger),
      ];
    }

    return [
      _StripItem(
        label: 'Firebase: terhubung',
        dotColor: palette.dashboard.ledGreen,
      ),
      _StripItem(label: 'Node: menunggu', dotColor: palette.dashboard.ledYellow),
    ];
  }

  TerraLed _defaultLedState(TerraStatus? status) {
    return switch (status) {
      TerraStatus.aman => TerraLed.biru,
      TerraStatus.waspada => TerraLed.kuning,
      TerraStatus.bahaya => TerraLed.merah,
      null => TerraLed.mati,
    };
  }

  String _ledLabel(TerraLed led) {
    return switch (led) {
      TerraLed.biru => SensorLabels.ledAman,
      TerraLed.kuning => SensorLabels.ledWaspada,
      TerraLed.merah => SensorLabels.ledBahaya,
      TerraLed.mati => SensorLabels.ledMati,
    };
  }

  String _defaultBuzzerLabel(TerraStatus? status) {
    return switch (status) {
      TerraStatus.aman => 'Buzzer: Mati',
      TerraStatus.waspada => 'Buzzer: Beep 1x/detik',
      TerraStatus.bahaya => 'Buzzer: Kontinu',
      null => 'Buzzer: -',
    };
  }
}

Color terminalStatusColor(TerraPalette palette, TerraStatus status) {
  return switch (status) {
    TerraStatus.aman => palette.safe,
    TerraStatus.waspada => palette.warning,
    TerraStatus.bahaya => palette.danger,
  };
}

class _StripItem {
  const _StripItem({required this.label, required this.dotColor});

  final String label;
  final Color dotColor;
}

class _ActuatorTelemetryStrip extends StatelessWidget {
  const _ActuatorTelemetryStrip({
    required this.items,
    required this.updatedLabel,
  });

  final List<_StripItem> items;
  final String updatedLabel;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Wrap(
      spacing: 14,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final item in items)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: item.dotColor,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TerraTypography.monoLabel(
                  palette.textSecondary,
                  size: 11,
                  weight: FontWeight.w500,
                ),
              ),
            ],
          ),
        Text(
          updatedLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TerraTypography.monoLabel(
            palette.textMuted,
            size: 11,
            weight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
