import 'package:flutter/foundation.dart';

import '../../../core/utils/number_format.dart';
import '../../dashboard/domain/dashboard_condition.dart';
import '../../dashboard/domain/realtime_telemetry.dart';
import '../../dashboard/domain/terra_status.dart';
import '../../history/domain/history_entry.dart';

/// Peran pengirim pesan di percakapan Asisten AI TERRA.
enum AiMessageRole { user, assistant }

/// Sumber jawaban asisten: layanan cloud Gemini atau penasihat lokal luring.
enum AiReplySource { gemini, localFallback }

/// Satu gelembung pesan di antarmuka percakapan Asisten TERRA.
@immutable
class AiChatMessage {
  const AiChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.timestamp,
    this.source = AiReplySource.localFallback,
    this.usedLiveContext = false,
  });

  final String id;
  final AiMessageRole role;
  final String text;
  final DateTime timestamp;
  final AiReplySource source;
  final bool usedLiveContext;

  bool get isUser => role == AiMessageRole.user;
}

/// Ringkasan konteks sensor real-time & riwayat 24 jam untuk analisis AI.
@immutable
class TerraSensorContext {
  const TerraSensorContext({
    required this.condition,
    this.telemetry,
    this.dataAge,
    this.serverNow,
    this.history = const [],
  });

  const TerraSensorContext.empty({this.serverNow})
    : condition = DashboardCondition.menungguData,
      telemetry = null,
      dataAge = null,
      history = const [];

  final DashboardCondition condition;
  final RealtimeTelemetry? telemetry;
  final Duration? dataAge;
  final DateTime? serverNow;
  final List<HistoryEntry> history;

  bool get hasLiveTelemetry => condition.isLive && telemetry != null;

  /// Menghitung entri riwayat dalam 24 jam terakhir terhadap [serverNow].
  List<HistoryEntry> recentHistory24h() {
    final anchor = serverNow;
    if (anchor == null) {
      return history;
    }
    final cutoff = anchor.subtract(const Duration(hours: 24));
    return history
        .where((entry) {
          final ts = entry.timestampDate;
          return ts != null && !ts.isBefore(cutoff);
        })
        .toList(growable: false);
  }

  /// Menyusun ringkasan terstruktur untuk disisipkan ke prompt Gemini.
  String toPromptContext() {
    final buffer = StringBuffer()
      ..writeln('Kondisi Dashboard: ${condition.heroTitle} (${condition.pillLabel})');

    final t = telemetry;
    if (t == null) {
      buffer.writeln('Telemetri /realtime: belum tersedia.');
    } else {
      final statusRaw = t.isSensorFault
          ? 'FAULT'
          : (t.status?.label ?? 'TIDAK_DIKENAL');
      buffer
        ..writeln('Status firmware (/realtime/status): $statusRaw')
        ..writeln('Usia data: ${formatRelative(dataAge)}')
        ..writeln(
          'Kemiringan: Roll ${formatAngle(t.roll)}, Pitch ${formatAngle(t.pitch)}, '
          'Efektif ${formatAngle(t.effectiveTilt)}, '
          'Tilt 3D ${formatAngle(t.tilt3d)}, Median 2 dtk ${formatAngle(t.tiltMed2s)}',
        )
        ..writeln(
          'Kelembapan tanah: ${formatPercent(t.moisture)} '
          '(ADC ${t.soilRawAdc ?? '-'}, Zona: ${t.soilZone?.wireValue ?? '-'})',
        )
        ..writeln('Getaran ADXL345: ${formatGram(t.vibrationGrams)}')
        ..writeln(
          'Udara DHT22: Suhu ${formatTemperature(t.airTemp)}, '
          'Kelembapan ${formatRelativeHumidity(t.airHumidity)}',
        )
        ..writeln(
          'Aktuator: ${t.ledLabel}, ${t.buzzerLabel}, sensor_fault=${t.isSensorFault}',
        );
    }

    final recent = recentHistory24h();
    if (recent.isEmpty) {
      buffer.writeln('Riwayat 24 jam (/history): belum ada perubahan status.');
    } else {
      final counts = <TerraStatus, int>{
        TerraStatus.aman: 0,
        TerraStatus.waspada: 0,
        TerraStatus.bahaya: 0,
      };
      for (final entry in recent) {
        counts[entry.statusBaru] = (counts[entry.statusBaru] ?? 0) + 1;
      }
      final latest = recent.first;
      buffer.writeln(
        'Riwayat 24 jam (${recent.length} catatan): '
        'BAHAYA=${counts[TerraStatus.bahaya]}x, '
        'WASPADA=${counts[TerraStatus.waspada]}x, '
        'AMAN=${counts[TerraStatus.aman]}x. '
        'Terbaru: ${latest.transitionLabel} -> ${latest.statusBaru.label} '
        'pada ${formatClock(latest.timestampDate)} (${latest.pemicu ?? "tanpa detail pemicu"}).',
      );
    }

    return buffer.toString().trim();
  }
}
