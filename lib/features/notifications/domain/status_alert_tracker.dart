import 'package:flutter/foundation.dart';

import '../../../core/utils/number_format.dart';
import '../../dashboard/domain/dashboard_view_state.dart';
import '../../dashboard/domain/terra_status.dart';

/// Data notifikasi lokal yang siap dikirim ke sistem operasi Android.
@immutable
class StatusAlertNotification {
  const StatusAlertNotification({
    required this.id,
    required this.previousStatus,
    required this.currentStatus,
    required this.title,
    required this.body,
    required this.payload,
    this.effectiveTiltText = '-',
    this.moistureText = '-',
    this.vibrationText = '-',
    this.ledLabel,
    this.buzzerLabel,
    this.triggeredAt,
  });

  static const int waspadaNotificationId = 1001;
  static const int bahayaNotificationId = 1002;

  final int id;
  final TerraStatus previousStatus;
  final TerraStatus currentStatus;
  final String title;
  final String body;
  final String payload;
  final String effectiveTiltText;
  final String moistureText;
  final String vibrationText;
  final String? ledLabel;
  final String? buzzerLabel;
  final DateTime? triggeredAt;
}

/// Melacak transisi status live untuk memicu peringatan lokal WASPADA / BAHAYA.
///
/// Notifikasi hanya dikirim saat status live berubah menjadi `WASPADA` atau
/// `BAHAYA`, dan tidak pernah dipicu pada pembacaan live pertama setelah
/// aplikasi dibuka maupun saat kondisi non-live (`menungguData`, `dataUsang`,
/// `koneksiTerputus`).
///
/// Batasan: notifikasi lokal hanya bekerja selama proses aplikasi TERRA masih
/// hidup (foreground atau background aktif). Notifikasi saat aplikasi
/// benar-benar tertutup membutuhkan FCM + Cloud Functions di luar ruang lingkup
/// versi ini.
class StatusAlertTracker {
  TerraStatus? _lastLiveStatus;

  TerraStatus? get lastLiveStatus => _lastLiveStatus;

  /// Mengevaluasi [state] terkini dan mengembalikan notifikasi jika terjadi
  /// perubahan status ke `WASPADA` atau `BAHAYA`.
  StatusAlertNotification? evaluate(DashboardViewState state) {
    if (!state.condition.isLive) {
      return null;
    }

    final current = state.condition.status;
    if (current == null) {
      return null;
    }

    final previous = _lastLiveStatus;
    _lastLiveStatus = current;

    if (previous == null ||
        previous == current ||
        current == TerraStatus.aman) {
      return null;
    }

    final telemetry = state.telemetry;
    final tilt = formatAngle(telemetry?.effectiveTilt);
    final moisture = formatPercent(telemetry?.moisture);
    final vibration = formatGram(telemetry?.vibrationGrams);

    if (current == TerraStatus.bahaya) {
      return StatusAlertNotification(
        id: StatusAlertNotification.bahayaNotificationId,
        previousStatus: previous,
        currentStatus: current,
        title: 'TERRA · Status BAHAYA',
        body:
            'Node-01 berubah dari ${previous.label} ke BAHAYA '
            '(kemiringan $tilt, kelembapan $moisture). '
            'Segera jauhi area lereng!',
        payload: 'status:BAHAYA',
        effectiveTiltText: tilt,
        moistureText: moisture,
        vibrationText: vibration,
        ledLabel: telemetry?.ledLabel,
        buzzerLabel: telemetry?.buzzerLabel,
        triggeredAt: state.serverNow,
      );
    }

    return StatusAlertNotification(
      id: StatusAlertNotification.waspadaNotificationId,
      previousStatus: previous,
      currentStatus: current,
      title: 'TERRA · Status WASPADA',
      body:
          'Node-01 berubah dari ${previous.label} ke WASPADA '
          '(kemiringan $tilt, kelembapan $moisture). '
          'Pantau lereng dan siap evakuasi.',
      payload: 'status:WASPADA',
      effectiveTiltText: tilt,
      moistureText: moisture,
      vibrationText: vibration,
      ledLabel: telemetry?.ledLabel,
      buzzerLabel: telemetry?.buzzerLabel,
      triggeredAt: state.serverNow,
    );
  }

  /// Menghapus riwayat status live terakhir saat pengguna keluar atau reset.
  void reset() {
    _lastLiveStatus = null;
  }
}
