/// Ambang visual dan waktu untuk Dashboard.
///
/// Sesuai Tech Spec, angka di sini **hanya** dipakai untuk bar, badge, dan
/// grafik. Status AMAN/WASPADA/BAHAYA tetap dibaca dari field `status` dan
/// tidak pernah dihitung ulang di aplikasi.
abstract final class ThresholdConfig {
  /// Data dianggap usang setelah 10 detik tanpa pembacaan baru.
  static const Duration dataStaleAfter = Duration(seconds: 10);

  /// Jendela grafik tren di memori aplikasi.
  static const Duration trendWindow = Duration(minutes: 5);

  /// Batas atas bar sudut efektif. Nilai di atas batas ditampilkan "45+".
  static const double maxTiltScale = 45;

  /// Skala penuh kelembapan tanah.
  static const double moistureMax = 100;

  /// Skala penuh grafik getaran (g).
  static const double vibrationMax = 0.5;

  /// Getaran di atas nilai ini dihitung sebagai satu kejadian pada ringkasan
  /// lima menit. Angka ini sementara dan hanya untuk tampilan.
  static const double vibrationEventThreshold = 0.1;

  /// Ambang sementara untuk badge/bar per sensor. Bukan penentu status.
  static const double tiltWaspada = 15;
  static const double tiltBahaya = 30;
  static const double moistureWaspada = 60;
  static const double moistureBahaya = 80;

  /// Batas jumlah titik agar grafik tetap ringan.
  static const int maxTrendPoints = 300;
}
