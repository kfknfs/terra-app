import 'package:flutter/foundation.dart';

/// Gaya coretan tangan yang digambar Geo di atas layar.
enum GeoMarkShape { box, circle, underline, arrow }

/// Elemen layar yang bisa ditunjuk Geo. [tabIndex]: 0 Dashboard, 1 Riwayat,
/// 2 Tentang. [subTabIndex] memilih sub-tab di Tentang (0 Pengaturan,
/// 1 Alarm & Izin, 2 Informasi) bila target berada di halaman tersebut.
enum GeoTargetId {
  dashboardClinometer(0, 'dashboard_clinometer'),
  dashboardMetrics(0, 'dashboard_metrics'),
  dashboardTrendChart(0, 'dashboard_trend_chart'),
  historyFilter(1, 'history_filter'),
  historyExportCsv(1, 'history_export_csv'),
  aboutThemeToggle(2, 'about_theme_toggle', subTabIndex: 0),
  aboutAppUpdate(2, 'about_app_update', subTabIndex: 0),
  aboutBackgroundMonitor(2, 'about_background_monitor', subTabIndex: 1),
  aboutWarningSound(2, 'about_warning_sound', subTabIndex: 1),
  aboutCalibrationInfo(2, 'about_calibration_info', subTabIndex: 2),
  aboutTeamInfo(2, 'about_team_info', subTabIndex: 2);

  const GeoTargetId(this.tabIndex, this.wireName, {this.subTabIndex});

  final int tabIndex;
  final String wireName;
  final int? subTabIndex;

  static GeoTargetId? fromWire(String raw) {
    final key = raw.trim().toLowerCase();
    for (final value in GeoTargetId.values) {
      if (value.wireName == key) {
        return value;
      }
    }
    return null;
  }
}

/// Satu aksi yang ditawarkan Geo: tombol di gelembung chat atau satu langkah
/// tur singkat.
@immutable
class GeoAction {
  const GeoAction({
    required this.target,
    required this.label,
    required this.calloutTitle,
    required this.calloutBody,
    this.markShape = GeoMarkShape.box,
    this.isTour = false,
    this.customSteps = const [],
  });

  final GeoTargetId target;
  final String label;
  final String calloutTitle;
  final String calloutBody;
  final GeoMarkShape markShape;
  final bool isTour;
  final List<GeoAction> customSteps;

  GeoAction asTourStep() => GeoAction(
    target: target,
    label: label,
    calloutTitle: calloutTitle,
    calloutBody: calloutBody,
    markShape: markShape,
    isTour: true,
    customSteps: customSteps,
  );

  /// Tur bertahap dinamis dari beberapa aksi yang dikirim Geo dalam 1 balasan.
  factory GeoAction.customTour(List<GeoAction> steps) {
    final first = steps.first;
    return GeoAction(
      target: first.target,
      label: 'Arahkan ${steps.length} langkah',
      calloutTitle: first.calloutTitle,
      calloutBody: first.calloutBody,
      markShape: first.markShape,
      isTour: true,
      customSteps: List<GeoAction>.unmodifiable(steps),
    );
  }

  /// Tombol pembuka tur 4 langkah. Dipetakan ke [terraQuickTourSteps].
  static const GeoAction tourStart = GeoAction(
    target: GeoTargetId.dashboardClinometer,
    label: 'Mulai tur 4 langkah',
    calloutTitle: 'Tur Cepat TERRA',
    calloutBody: 'Keliling empat fitur utama bersama Geo.',
    isTour: true,
  );

  /// Katalog aksi per target, dipakai penasihat lokal dan parser tag.
  static GeoAction forTarget(GeoTargetId id) => _catalog[id]!;

  static const Map<GeoTargetId, GeoAction> _catalog = {
    GeoTargetId.dashboardClinometer: GeoAction(
      target: GeoTargetId.dashboardClinometer,
      label: 'Tunjukkan klinometer',
      calloutTitle: 'Klinometer Lereng',
      calloutBody:
          'Penampang tanah ini bergerak mengikuti sudut kemiringan node. '
          'Retakan muncul saat status WASPADA atau BAHAYA.',
      markShape: GeoMarkShape.box,
    ),
    GeoTargetId.dashboardMetrics: GeoAction(
      target: GeoTargetId.dashboardMetrics,
      label: 'Tunjukkan data sensor',
      calloutTitle: 'Matriks Sensor',
      calloutBody:
          'Kemiringan, kelembapan tanah, getaran, dan udara dari node. '
          'Angkanya diperbarui langsung dari Firebase.',
      markShape: GeoMarkShape.circle,
    ),
    GeoTargetId.dashboardTrendChart: GeoAction(
      target: GeoTargetId.dashboardTrendChart,
      label: 'Tunjukkan grafik tren',
      calloutTitle: 'Grafik 5 Menit',
      calloutBody:
          'Arah perubahan sudut dan kelembapan beberapa menit terakhir. '
          'Sentuh grafik untuk melihat nilai di titik tertentu.',
      markShape: GeoMarkShape.underline,
    ),
    GeoTargetId.historyFilter: GeoAction(
      target: GeoTargetId.historyFilter,
      label: 'Tunjukkan filter riwayat',
      calloutTitle: 'Filter Status',
      calloutBody:
          'Pilih Aman, Waspada, atau Bahaya untuk menyaring perubahan '
          'status yang tercatat.',
      markShape: GeoMarkShape.box,
    ),
    GeoTargetId.historyExportCsv: GeoAction(
      target: GeoTargetId.historyExportCsv,
      label: 'Tunjukkan ekspor CSV',
      calloutTitle: 'Ekspor CSV',
      calloutBody:
          'Bagikan riwayat yang sedang tampil sebagai berkas CSV lewat '
          'aplikasi pilihanmu.',
      markShape: GeoMarkShape.circle,
    ),
    GeoTargetId.aboutThemeToggle: GeoAction(
      target: GeoTargetId.aboutThemeToggle,
      label: 'Tunjukkan pengaturan tema',
      calloutTitle: 'Tema Tampilan',
      calloutBody:
          'Ganti antara tema gelap, terang, atau ikut pengaturan HP.',
      markShape: GeoMarkShape.box,
    ),
    GeoTargetId.aboutAppUpdate: GeoAction(
      target: GeoTargetId.aboutAppUpdate,
      label: 'Tunjukkan cek pembaruan',
      calloutTitle: 'Pembaruan Aplikasi OTA',
      calloutBody:
          'Ketuk Periksa Pembaruan di sini untuk mengecek dan memasang versi '
          'terbaru TERRA.',
      markShape: GeoMarkShape.box,
    ),
    GeoTargetId.aboutBackgroundMonitor: GeoAction(
      target: GeoTargetId.aboutBackgroundMonitor,
      label: 'Tunjukkan izin alarm',
      calloutTitle: 'Pemantauan Latar',
      calloutBody:
          'Aktifkan agar alarm tetap muncul saat TERRA ditutup. Di sini ada '
          'tombol tes pop-up 5 detik dan pengecekan izin.',
      markShape: GeoMarkShape.box,
    ),
    GeoTargetId.aboutWarningSound: GeoAction(
      target: GeoTargetId.aboutWarningSound,
      label: 'Tunjukkan suara peringatan',
      calloutTitle: 'Suara Peringatan',
      calloutBody:
          'Matikan atau nyalakan suara di dalam aplikasi. Getaran tetap '
          'jalan dan notifikasi tetap dikirim.',
      markShape: GeoMarkShape.underline,
    ),
    GeoTargetId.aboutCalibrationInfo: GeoAction(
      target: GeoTargetId.aboutCalibrationInfo,
      label: 'Tunjukkan ambang ML',
      calloutTitle: 'Ambang Kalibrasi ML',
      calloutBody:
          'Buka baris ini untuk melihat ambang kemiringan, zona K-Means tanah, '
          'dan hysteresis ESP32.',
      markShape: GeoMarkShape.box,
    ),
    GeoTargetId.aboutTeamInfo: GeoAction(
      target: GeoTargetId.aboutTeamInfo,
      label: 'Tunjukkan tim pengembang',
      calloutTitle: 'Tim Pengembang',
      calloutBody: 'Kenalan dengan 6 anggota Kelompok Aphelion IK-2B.',
      markShape: GeoMarkShape.box,
    ),
  };
}

/// Tur singkat 4 langkah.
final List<GeoAction> terraQuickTourSteps = List<GeoAction>.unmodifiable([
  GeoAction.forTarget(GeoTargetId.dashboardClinometer).asTourStep(),
  GeoAction.forTarget(GeoTargetId.dashboardMetrics).asTourStep(),
  GeoAction.forTarget(GeoTargetId.dashboardTrendChart).asTourStep(),
  GeoAction.forTarget(GeoTargetId.aboutBackgroundMonitor).asTourStep(),
]);

final RegExp _actionTag = RegExp(r'\[ACTION:([a-z_]+)\]', caseSensitive: false);

/// Hasil pemisahan tag `[ACTION:target]` dari teks balasan AI.
@immutable
class ParsedGeoReply {
  const ParsedGeoReply({required this.text, required this.actions});

  final String text;
  final List<GeoAction> actions;
}

/// Mengambil tag aksi dari balasan AI cloud. Tag yang tidak dikenal dibuang,
/// tag ganda dihitung sekali, dan teks dikembalikan tanpa tag.
ParsedGeoReply parseGeoActionTags(String rawText) {
  final seen = <GeoTargetId>{};
  final actions = <GeoAction>[];
  for (final match in _actionTag.allMatches(rawText)) {
    final id = GeoTargetId.fromWire(match.group(1) ?? '');
    if (id != null && seen.add(id)) {
      actions.add(GeoAction.forTarget(id));
    }
  }
  final cleaned = rawText
      .replaceAll(_actionTag, '')
      .replaceAll(RegExp(r'[ \t]+\n'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
  return ParsedGeoReply(text: cleaned, actions: List.unmodifiable(actions));
}
