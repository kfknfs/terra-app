/// Ambang visual, referensi kalibrasi ML, dan batas waktu Dashboard.
///
/// Sesuai Tech Spec, angka di sini **tidak pernah** dipakai untuk menghitung
/// ulang `TerraStatus` di aplikasi. Status (`AMAN`/`WASPADA`/`BAHAYA`) tetap
/// selalu dibaca langsung dari field `/realtime/status` kiriman ESP32.
///
/// Nilai ambang kemiringan dan zonasi kelembapan di bawah ini diselaraskan
/// dengan firmware produksi `APHELION_Production_ESP32.ino` dan hasil
/// kalibrasi ML 10 sesi bersih akuarium (`aphelion_ml_thresholds.h`, 8 Des 2026).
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
  /// lima menit.
  static const double vibrationEventThreshold = 0.1;

  /// Ambang referensi ML kemiringan (`tilt_med_2s` 2 detik, hysteresis 1.0°):
  /// WASPADA >= 3.0°, BAHAYA tanah BASAH >= 14.0°, LEMBAP/KERING >= 16.0°.
  static const double tiltWaspada = 3.0;
  static const double tiltBahaya = 14.0;
  static const double tiltBahayaNormal = 16.0;
  static const double tiltHysteresis = 1.0;

  /// Batas K-Means 1D ADC tanah (12-bit ESP32: kecil = basah).
  /// < 1809 => BASAH (~>= 69,4%), 1809..3368 => LEMBAP (~22,0%..69,4%),
  /// >= 3369 => KERING (~< 22,0%) pada skala 4095=0%..800=100%.
  static const int soilBasahMaxAdc = 1809;
  static const int soilLembapMaxAdc = 3369;

  /// Ambang referensi zonasi kelembapan visual setara K-Means 1D (%).
  static const double moistureWaspada = 22.0;
  static const double moistureBahaya = 69.4;

  /// Batas titik grafik tren 5 menit untuk streaming ESP32 2 Hz (500 ms) plus
  /// burst instan 200 ms agar grafik tidak terpotong sebelum 5 menit.
  static const int maxTrendPoints = 1200;
}
