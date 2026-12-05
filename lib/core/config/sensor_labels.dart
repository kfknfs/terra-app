/// Nama sensor dan label aktuator yang tampil di UI.
///
/// Semua label disimpan di satu tempat agar perubahan dari tim hardware cukup
/// dilakukan di sini. Catatan: firmware memakai `led_blue` untuk kondisi AMAN,
/// sedangkan Figma menulis "LED Hijau"; label mengikuti Figma sampai tim
/// memutuskan warna final.
abstract final class SensorLabels {
  static const String node = 'Node-01 · Miniatur Lereng';
  static const String tilt = 'MPU + ADXL';
  static const String mpu = 'MPU-6050';
  static const String adxl = 'ADXL345';
  static const String moisture = 'Soil v1.2';
  static const String vibration = 'ADXL345';

  static const String ledAman = 'LED Hijau';
  static const String ledWaspada = 'LED Kuning';
  static const String ledBahaya = 'LED Merah';
  static const String ledMati = 'LED Mati';
}
