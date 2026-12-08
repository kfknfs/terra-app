import 'package:flutter/material.dart';

import '../../../../core/config/sensor_labels.dart';
import '../../../../core/motion/terra_motion.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/utils/number_format.dart';
import '../../domain/dashboard_condition.dart';
import '../../domain/dashboard_view_state.dart';
import '../../domain/realtime_telemetry.dart';
import '../../domain/terra_status.dart';
import '../dashboard_style.dart';
import 'dashboard_card.dart';

/// Kartu ringkasan kondisi di bagian atas Dashboard.
///
/// Varian visual mengikuti kondisi: hero penuh warna untuk status live,
/// sedangkan data usang, koneksi terputus, dan menunggu data memakai garis
/// putus-putus agar jelas bukan pembacaan terkini.
class DashboardHero extends StatelessWidget {
  const DashboardHero({super.key, required this.state, this.onRetry});

  final DashboardViewState state;
  final Future<void> Function()? onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final condition = state.condition;
    final accent = condition.accent(palette);
    final isLive = condition.isLive;
    final duration = TerraMotion.duration(context, TerraMotion.medium);

    return AnimatedContainer(
      duration: duration,
      curve: TerraMotion.curveOut,
      decoration: BoxDecoration(
        gradient: dashboardHeroGradient(palette, condition),
        borderRadius: BorderRadius.circular(24),
        border: isLive
            ? Border.all(color: accent.withValues(alpha: 0.30))
            : null,
        boxShadow: [
          BoxShadow(
            color: palette.dashboard.heroShadow,
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          if (!isLive)
            Positioned.fill(
              child: CustomPaint(
                painter: DashedRoundedBorderPainter(
                  color: accent.withValues(alpha: 0.55),
                  radius: 24,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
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
                            style: TextStyle(
                              fontSize: 11,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: condition.textColor(palette),
                            ),
                          ),
                          const SizedBox(height: 6),
                          if (isLive)
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                condition.heroTitle,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 34,
                                  height: 1.04,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.6,
                                  color: condition.textColor(palette),
                                ),
                              ),
                            )
                          else
                            Text(
                              condition.heroTitle,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 25,
                                height: 1.08,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.4,
                                color: condition.textColor(palette),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    _HeroBadge(condition: condition, accent: accent),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  _description(),
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.5,
                    color: palette.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(spacing: 8, runSpacing: 8, children: _chips(palette)),
                if (condition.isOffline && onRetry != null) ...[
                  const SizedBox(height: 14),
                  TerraTapScale(
                    child: SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton.icon(
                        onPressed: () => onRetry!(),
                        style: FilledButton.styleFrom(
                          backgroundColor: palette.dashboard.retryButton,
                          foregroundColor: palette.dashboard.retryButtonText,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 19),
                        label: const Text(
                          'Coba sambungkan lagi',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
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

  List<Widget> _chips(TerraPalette palette) {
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
        _HeroChip(
          label: ledLabel,
          dotColor: dashboardLedColor(palette, effectiveLed),
        ),
        _HeroChip(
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
        _HeroChip(
          label: 'Terakhir ${formatClock(state.displayedUpdatedAt)}',
          dotColor: palette.dashboard.stale,
        ),
        if (status != null)
          _HeroChip(
            label: 'Status terakhir: ${status.label}',
            dotColor: terminalStatusColor(palette, status),
          ),
      ];
    }

    if (condition.isOffline) {
      final last = formatClock(state.displayedUpdatedAt);
      return [
        _HeroChip(label: 'Mode offline', dotColor: palette.dashboard.offline),
        _HeroChip(
          label: 'Data tersimpan ${last == '-' ? '(tidak ada)' : last}',
          dotColor: palette.dashboard.offline,
        ),
      ];
    }

    if (telemetry?.isSensorFault ?? false) {
      return [
        _HeroChip(
          label: 'Firebase: terhubung',
          dotColor: palette.dashboard.ledGreen,
        ),
        _HeroChip(label: 'Sensor: gangguan', dotColor: palette.danger),
      ];
    }

    return [
      _HeroChip(
        label: 'Firebase: terhubung',
        dotColor: palette.dashboard.ledGreen,
      ),
      _HeroChip(label: 'Node: menunggu', dotColor: palette.dashboard.ledYellow),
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

/// Warna status yang dipakai chip "status terakhir".
Color terminalStatusColor(TerraPalette palette, TerraStatus status) {
  return switch (status) {
    TerraStatus.aman => palette.safe,
    TerraStatus.waspada => palette.warning,
    TerraStatus.bahaya => palette.danger,
  };
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.label, required this.dotColor});

  final String label;
  final Color dotColor;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: palette.dashboard.chipSurface.withValues(alpha: 0.78),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.dashboard.chipBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(shape: BoxShape.circle, color: dotColor),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.1,
                fontWeight: FontWeight.w600,
                color: palette.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge({required this.condition, required this.accent});

  final DashboardCondition condition;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final filled = condition.isLive;
    final iconColor = filled
        ? (palette.brightness == Brightness.dark
              ? palette.background
              : Theme.of(context).colorScheme.onPrimary)
        : accent;
    final duration = TerraMotion.duration(context, TerraMotion.medium);
    // Koreksi optik ikon segitiga peringatan agar terlihat seimbang di lingkaran.
    final opticalDy = condition == DashboardCondition.waspada ? -1.5 : 0.0;

    return SizedBox(
      width: 92,
      height: 92,
      child: Stack(
        alignment: Alignment.center,
        children: [
          _ring(92, 0.08, duration),
          _ring(72, 0.14, duration),
          AnimatedContainer(
            duration: duration,
            curve: TerraMotion.curveOut,
            width: 54,
            height: 54,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: filled
                  ? accent
                  : Color.alphaBlend(
                      accent.withValues(alpha: 0.28),
                      palette.surface,
                    ),
            ),
            child: Transform.translate(
              offset: Offset(0, opticalDy),
              child: Icon(condition.icon, size: 26, color: iconColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ring(double size, double alpha, Duration duration) {
    return AnimatedContainer(
      duration: duration,
      curve: TerraMotion.curveOut,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: accent.withValues(alpha: alpha),
      ),
    );
  }
}
