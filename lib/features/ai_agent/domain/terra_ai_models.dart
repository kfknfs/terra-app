import 'package:flutter/foundation.dart';

import '../../../core/config/threshold_config.dart';
import '../../../core/utils/number_format.dart';
import '../../about/domain/terra_project_info.dart';
import '../../dashboard/domain/dashboard_condition.dart';
import '../../dashboard/domain/dashboard_view_state.dart';
import '../../dashboard/domain/realtime_telemetry.dart';
import '../../dashboard/domain/terra_status.dart';
import '../../history/domain/history_entry.dart';
import 'geo_actions.dart';
import 'geo_weather.dart';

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
    this.actions = const [],
  });

  final String id;
  final AiMessageRole role;
  final String text;
  final DateTime timestamp;
  final AiReplySource source;
  final bool usedLiveContext;

  /// Tombol aksi Geo (mis. Tunjukkan di layar) di bawah gelembung.
  final List<GeoAction> actions;

  bool get isUser => role == AiMessageRole.user;
}

/// Arah perubahan sebuah besaran dalam jendela tren.
enum TrendDirection { naik, stabil, turun }

/// Ringkasan tren sudut dan kelembapan dari jendela grafik lima menit.
@immutable
class TerraTrendAnalysis {
  const TerraTrendAnalysis({
    required this.isAvailable,
    this.span = Duration.zero,
    this.tiltNow,
    this.tiltDelta = 0,
    this.tiltDirection = TrendDirection.stabil,
    this.moistureNow,
    this.moistureDelta = 0,
    this.moistureDirection = TrendDirection.stabil,
  });

  const TerraTrendAnalysis.unavailable() : this(isAvailable: false);

  final bool isAvailable;
  final Duration span;
  final double? tiltNow;
  final double tiltDelta;
  final TrendDirection tiltDirection;
  final double? moistureNow;
  final double moistureDelta;
  final TrendDirection moistureDirection;

  /// Sisa derajat sebelum ambang WASPADA. Negatif bila sudah terlewati.
  double? get marginToWaspada =>
      tiltNow == null ? null : ThresholdConfig.tiltWaspada - tiltNow!;

  /// Sisa derajat sebelum ambang BAHAYA tanah basah.
  double? get marginToBahaya =>
      tiltNow == null ? null : ThresholdConfig.tiltBahaya - tiltNow!;

  static String directionLabel(TrendDirection d) => switch (d) {
    TrendDirection.naik => 'naik',
    TrendDirection.turun => 'turun',
    TrendDirection.stabil => 'stabil',
  };

  static TerraTrendAnalysis fromPoints(List<TrendPoint> points) {
    if (points.length < 3) {
      return const TerraTrendAnalysis.unavailable();
    }
    final first = points.first;
    final last = points.last;
    final tiltNow = last.tilt;
    final tiltDelta =
        (last.tilt != null && first.tilt != null) ? last.tilt! - first.tilt! : 0.0;
    final moistureDelta = (last.moisture != null && first.moisture != null)
        ? last.moisture! - first.moisture!
        : 0.0;
    TrendDirection dir(double delta, double epsilon) {
      if (delta > epsilon) {
        return TrendDirection.naik;
      }
      if (delta < -epsilon) {
        return TrendDirection.turun;
      }
      return TrendDirection.stabil;
    }

    return TerraTrendAnalysis(
      isAvailable: true,
      span: last.timestamp.difference(first.timestamp),
      tiltNow: tiltNow,
      tiltDelta: tiltDelta,
      tiltDirection: dir(tiltDelta, 0.5),
      moistureNow: last.moisture,
      moistureDelta: moistureDelta,
      moistureDirection: dir(moistureDelta, 1.5),
    );
  }
}

/// Ringkasan konteks sensor real-time, riwayat 24 jam, dan akun aktif untuk AI.
@immutable
class TerraSensorContext {
  const TerraSensorContext({
    required this.condition,
    this.telemetry,
    this.dataAge,
    this.serverNow,
    this.history = const [],
    this.trend = const [],
    this.weather,
    this.activeUserName,
    this.activeUserEmail,
    this.includeSensorContext = true,
  });

  const TerraSensorContext.empty({
    this.serverNow,
    this.activeUserName,
    this.activeUserEmail,
  }) : condition = DashboardCondition.menungguData,
       telemetry = null,
       dataAge = null,
       history = const [],
       trend = const [],
       weather = null,
       includeSensorContext = false;

  final DashboardCondition condition;
  final RealtimeTelemetry? telemetry;
  final Duration? dataAge;
  final DateTime? serverNow;
  final List<HistoryEntry> history;
  final List<TrendPoint> trend;
  final TerraWeatherForecast? weather;
  final String? activeUserName;
  final String? activeUserEmail;
  final bool includeSensorContext;

  TerraTrendAnalysis analyzeTrend() => TerraTrendAnalysis.fromPoints(trend);

  bool get hasActiveUser =>
      (activeUserName != null && activeUserName!.trim().isNotEmpty) ||
      (activeUserEmail != null && activeUserEmail!.trim().isNotEmpty);

  TerraSensorContext copyWith({
    TerraWeatherForecast? weather,
    String? activeUserName,
    String? activeUserEmail,
    bool? includeSensorContext,
  }) {
    return TerraSensorContext(
      condition: condition,
      telemetry: telemetry,
      dataAge: dataAge,
      serverNow: serverNow,
      history: history,
      trend: trend,
      weather: weather ?? this.weather,
      activeUserName: activeUserName ?? this.activeUserName,
      activeUserEmail: activeUserEmail ?? this.activeUserEmail,
      includeSensorContext: includeSensorContext ?? this.includeSensorContext,
    );
  }

  /// Ringkasan akun yang sedang login di aplikasi TERRA.
  String toUserContext() {
    if (!hasActiveUser) {
      return '';
    }
    final name = activeUserName?.trim() ?? '';
    final email = activeUserEmail?.trim() ?? '';
    final matched =
        TerraProjectInfo.findMemberInText(name) ??
        TerraProjectInfo.findMemberInText(email);
    final buffer = StringBuffer();
    if (name.isNotEmpty) {
      buffer.writeln('Nama akun: $name');
    }
    if (email.isNotEmpty) {
      buffer.writeln('Email: $email');
    }
    if (matched != null) {
      buffer.writeln(
        'Identitas di tim pengembang: ${matched.name} (${matched.role}, '
        '${TerraProjectInfo.groupName} ${TerraProjectInfo.className})',
      );
    }
    return buffer.toString().trim();
  }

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

    final analysis = analyzeTrend();
    if (analysis.isAvailable) {
      buffer.writeln(
        'Tren ${formatDurationId(analysis.span)} terakhir: sudut '
        '${TerraTrendAnalysis.directionLabel(analysis.tiltDirection)} '
        '(${analysis.tiltDelta >= 0 ? "+" : ""}${formatNumber(analysis.tiltDelta)} derajat), '
        'kelembapan tanah '
        '${TerraTrendAnalysis.directionLabel(analysis.moistureDirection)} '
        '(${analysis.moistureDelta >= 0 ? "+" : ""}${formatNumber(analysis.moistureDelta)} persen). '
        'Sisa ke WASPADA ${formatNumber(analysis.marginToWaspada)} derajat, '
        'ke BAHAYA basah ${formatNumber(analysis.marginToBahaya)} derajat.',
      );
    }

    final forecast = weather;
    if (forecast != null) {
      buffer.writeln('Prakiraan hujan: ${forecast.summaryLine}');
    }

    return buffer.toString().trim();
  }
}
