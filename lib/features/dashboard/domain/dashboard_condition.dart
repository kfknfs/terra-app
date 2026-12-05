import '../../../core/config/threshold_config.dart';
import 'terra_status.dart';

/// Enam kondisi tampilan Dashboard.
///
/// Urutan prioritas: [koneksiTerputus] > [menungguData] > [dataUsang] >
/// status live ([aman], [waspada], [bahaya]).
enum DashboardCondition {
  koneksiTerputus,
  menungguData,
  dataUsang,
  aman,
  waspada,
  bahaya;

  bool get isOffline => this == DashboardCondition.koneksiTerputus;
  bool get isWaiting => this == DashboardCondition.menungguData;
  bool get isStale => this == DashboardCondition.dataUsang;
  bool get isLive =>
      this == DashboardCondition.aman ||
      this == DashboardCondition.waspada ||
      this == DashboardCondition.bahaya;

  /// Status firmware yang mendasari kondisi live.
  TerraStatus? get status {
    return switch (this) {
      DashboardCondition.aman => TerraStatus.aman,
      DashboardCondition.waspada => TerraStatus.waspada,
      DashboardCondition.bahaya => TerraStatus.bahaya,
      _ => null,
    };
  }

  /// Label pill kecil di header.
  String get pillLabel {
    return switch (this) {
      DashboardCondition.koneksiTerputus => 'Offline',
      DashboardCondition.menungguData => 'Menunggu',
      DashboardCondition.dataUsang => 'Usang',
      DashboardCondition.aman => 'Live',
      DashboardCondition.waspada => 'Live',
      DashboardCondition.bahaya => 'Live',
    };
  }

  /// Judul besar pada hero.
  String get heroTitle {
    return switch (this) {
      DashboardCondition.koneksiTerputus => 'KONEKSI TERPUTUS',
      DashboardCondition.menungguData => 'MENUNGGU DATA',
      DashboardCondition.dataUsang => 'DATA USANG',
      DashboardCondition.aman => 'AMAN',
      DashboardCondition.waspada => 'WASPADA',
      DashboardCondition.bahaya => 'BAHAYA',
    };
  }
}

/// Menentukan kondisi Dashboard dari koneksi, kesegaran, dan status firmware.
///
/// Fungsi murni ini menjadi satu-satunya tempat aturan prioritas agar mudah
/// diuji tanpa widget maupun Firebase.
DashboardCondition resolveDashboardCondition({
  required bool connected,
  required bool hasReading,
  required Duration? age,
  required TerraStatus? status,
  Duration staleAfter = ThresholdConfig.dataStaleAfter,
}) {
  if (!connected) {
    return DashboardCondition.koneksiTerputus;
  }
  if (!hasReading || status == null) {
    return DashboardCondition.menungguData;
  }
  if (age == null || age > staleAfter) {
    return DashboardCondition.dataUsang;
  }
  return switch (status) {
    TerraStatus.aman => DashboardCondition.aman,
    TerraStatus.waspada => DashboardCondition.waspada,
    TerraStatus.bahaya => DashboardCondition.bahaya,
  };
}

/// Apakah usia data melewati ambang usang.
bool isReadingStale(
  Duration? age, {
  Duration staleAfter = ThresholdConfig.dataStaleAfter,
}) {
  return age == null || age > staleAfter;
}
