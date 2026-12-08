import 'package:flutter/foundation.dart';

import '../../../core/utils/number_format.dart';
import '../../dashboard/domain/dashboard_view_state.dart';
import '../../dashboard/domain/realtime_telemetry.dart';
import '../../dashboard/domain/terra_status.dart';

/// Data peringatan status aktif untuk notifikasi Android dan pop-up alarm.
@immutable
class StatusAlertNotification {
  const StatusAlertNotification({
    required this.id,
    this.previousStatus,
    required this.currentStatus,
    required this.title,
    required this.body,
    required this.payload,
    this.effectiveTiltText = '-',
    this.moistureText = '-',
    this.vibrationText = '-',
    this.ledLabel,
    this.ledState,
    this.buzzerLabel,
    this.buzzerActive,
    this.triggeredAt,
  });

  static const int waspadaNotificationId = 1001;
  static const int bahayaNotificationId = 1002;

  final int id;
  final TerraStatus? previousStatus;
  final TerraStatus currentStatus;
  final String title;
  final String body;
  final String payload;
  final String effectiveTiltText;
  final String moistureText;
  final String vibrationText;
  final String? ledLabel;
  final TerraLed? ledState;
  final String? buzzerLabel;
  final bool? buzzerActive;
  final DateTime? triggeredAt;

  /// Menyegarkan nilai sensor dan status aktuator dari [state] tanpa mengubah
  /// identitas transisi maupun payload awal peringatan.
  StatusAlertNotification copyWithTelemetry(DashboardViewState state) {
    final telemetry = state.telemetry;
    return StatusAlertNotification(
      id: id,
      previousStatus: previousStatus,
      currentStatus: currentStatus,
      title: title,
      body: body,
      payload: payload,
      effectiveTiltText: formatAngle(telemetry?.effectiveTilt),
      moistureText: formatPercent(telemetry?.moisture),
      vibrationText: formatGram(telemetry?.vibrationGrams),
      ledLabel: telemetry?.ledLabel,
      ledState: telemetry?.ledState,
      buzzerLabel: telemetry?.buzzerLabel,
      buzzerActive: telemetry?.buzzerActive == null
          ? null
          : telemetry!.buzzerActive != 0,
      triggeredAt: state.serverNow,
    );
  }

  /// Membangun peringatan pop-up dari payload service latar native Android.
  ///
  /// Mengembalikan `null` bila status bukan `WASPADA` atau `BAHAYA`.
  static StatusAlertNotification? fromNativeEmergencyPayload(
    Map<Object?, Object?> rawPayload,
  ) {
    final current = TerraStatus.parse(rawPayload['status']);
    if (current == null || current == TerraStatus.aman) {
      return null;
    }

    final previous = TerraStatus.parse(rawPayload['previous_status']);
    final telemetry = RealtimeTelemetry.fromMap(rawPayload);
    final triggeredMs =
        (rawPayload['triggered_at_ms'] as num?)?.toInt() ??
        telemetry.timestamp;
    final triggeredAt = triggeredMs != null && triggeredMs > 0
        ? DateTime.fromMillisecondsSinceEpoch(triggeredMs)
        : null;

    return StatusAlertTracker.buildFromTelemetry(
      telemetry: telemetry,
      triggeredAt: triggeredAt,
      previous: previous,
      current: current,
    );
  }
}

/// Hasil evaluasi status live untuk memisahkan pengiriman notifikasi tray OS
/// dan tampilan pop-up alarm di dalam aplikasi.
@immutable
class StatusAlertEvaluation {
  const StatusAlertEvaluation({this.systemNotification, this.popupAlert});

  final StatusAlertNotification? systemNotification;
  final StatusAlertNotification? popupAlert;
}

/// Melacak status live untuk memicu notifikasi lokal dan pop-up alarm.
///
/// Notifikasi sistem hanya dikirim saat status live berpindah menjadi
/// `WASPADA` atau `BAHAYA`, dan tidak pernah dipicu pada pembacaan live pertama
/// setelah aplikasi dibuka maupun saat kondisi non-live (`menungguData`,
/// `dataUsang`, `koneksiTerputus`).
///
/// Sebaliknya, pop-up alarm dalam aplikasi tetap muncul segera jika pembacaan
/// live pertama saat aplikasi dibuka sudah berstatus `WASPADA` atau `BAHAYA`.
///
/// Batasan: notifikasi lokal hanya bekerja selama proses aplikasi TERRA masih
/// hidup (foreground atau background aktif). Notifikasi saat aplikasi
/// benar-benar tertutup membutuhkan FCM + Cloud Functions di luar ruang lingkup
/// versi ini.
class StatusAlertTracker {
  TerraStatus? _lastLiveStatus;

  TerraStatus? get lastLiveStatus => _lastLiveStatus;

  /// Mengevaluasi [state] terkini secara rinci untuk notifikasi tray dan pop-up.
  StatusAlertEvaluation evaluateDetailed(DashboardViewState state) {
    if (!state.condition.isLive) {
      return const StatusAlertEvaluation();
    }

    final current = state.condition.status;
    if (current == null) {
      return const StatusAlertEvaluation();
    }

    final previous = _lastLiveStatus;
    _lastLiveStatus = current;

    if (previous == null) {
      if (current == TerraStatus.aman) {
        return const StatusAlertEvaluation();
      }
      return StatusAlertEvaluation(
        popupAlert: _buildAlert(state, previous: null, current: current),
      );
    }

    if (previous == current || current == TerraStatus.aman) {
      return const StatusAlertEvaluation();
    }

    final alert = _buildAlert(state, previous: previous, current: current);
    return StatusAlertEvaluation(systemNotification: alert, popupAlert: alert);
  }

  /// Mengevaluasi [state] terkini dan mengembalikan notifikasi sistem jika
  /// terjadi perubahan status ke `WASPADA` atau `BAHAYA`.
  StatusAlertNotification? evaluate(DashboardViewState state) {
    return evaluateDetailed(state).systemNotification;
  }

  StatusAlertNotification _buildAlert(
    DashboardViewState state, {
    required TerraStatus? previous,
    required TerraStatus current,
  }) {
    return buildFromTelemetry(
      telemetry: state.telemetry,
      triggeredAt: state.serverNow,
      previous: previous,
      current: current,
    );
  }

  /// Menyusun objek peringatan konsisten untuk tracker Flutter dan alarm native.
  static StatusAlertNotification buildFromTelemetry({
    required RealtimeTelemetry? telemetry,
    required DateTime? triggeredAt,
    required TerraStatus? previous,
    required TerraStatus current,
  }) {
    final tilt = formatAngle(telemetry?.effectiveTilt);
    final moisture = formatPercent(telemetry?.moisture);
    final vibration = formatGram(telemetry?.vibrationGrams);
    final isDanger = current == TerraStatus.bahaya;
    final prefix = previous != null
        ? 'Node-01 berubah dari ${previous.label} ke ${current.label}'
        : 'Node-01 dalam kondisi ${current.label}';
    final guidance = isDanger
        ? 'Segera jauhi area lereng!'
        : 'Pantau lereng dan siap evakuasi.';

    return StatusAlertNotification(
      id: isDanger
          ? StatusAlertNotification.bahayaNotificationId
          : StatusAlertNotification.waspadaNotificationId,
      previousStatus: previous,
      currentStatus: current,
      title: 'TERRA · Status ${current.label}',
      body: '$prefix (kemiringan $tilt, kelembapan $moisture). $guidance',
      payload: 'status:${current.label}',
      effectiveTiltText: tilt,
      moistureText: moisture,
      vibrationText: vibration,
      ledLabel: telemetry?.ledLabel,
      ledState: telemetry?.ledState,
      buzzerLabel: telemetry?.buzzerLabel,
      buzzerActive: telemetry?.buzzerActive == null
          ? null
          : telemetry!.buzzerActive != 0,
      triggeredAt: triggeredAt,
    );
  }

  /// Menghapus riwayat status live terakhir saat pengguna keluar atau reset.
  void reset() {
    _lastLiveStatus = null;
  }
}
