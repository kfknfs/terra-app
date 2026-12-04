import '../../data/models/node_status.dart';

/// Label perangkat keras dan indikator TERRA dalam satu berkas.
///
/// Jika konfigurasi sensor atau warna LED berubah di firmware, cukup ubah
/// konstanta di sini tanpa menyentuh widget.
abstract final class SensorLabels {
  static const String nodeTitle = 'Node-01 · Miniatur Lereng';

  /// Sensor kemiringan aktif (MPU-6050 disimpan sebagai cadangan).
  static const String kemiringan = 'ADXL345';

  /// Sensor getaran aktif.
  static const String getaran = 'ADXL345';

  /// Sensor kelembapan tanah aktif.
  static const String kelembapanTanah = 'Soil Moisture';

  static const String ledAman = 'LED Biru';
  static const String ledWaspada = 'LED Kuning';
  static const String ledBahaya = 'LED Merah';
  static const String ledMati = 'LED Mati';

  static const String buzzerMati = 'Buzzer: Mati';
  static const String buzzerAktif = 'Buzzer: Aktif';

  /// Ringkasan sensor aktif untuk footer Dashboard.
  static String get ringkasanSensor => '$kemiringan · $kelembapanTanah';

  /// Memetakan status pin LED dari firmware menjadi label chip di hero.
  static String ledLabel({
    required bool ledBlue,
    required bool ledYellow,
    required bool ledRed,
  }) {
    if (ledRed) {
      return ledBahaya;
    }
    if (ledYellow) {
      return ledWaspada;
    }
    if (ledBlue) {
      return ledAman;
    }
    return ledMati;
  }

  /// Memetakan status buzzer dari firmware menjadi label chip di hero.
  static String buzzerLabel({
    required bool buzzerActive,
    NodeStatus? status,
  }) {
    if (!buzzerActive) {
      return buzzerMati;
    }
    return buzzerAktif;
  }
}
