/// Nama sensor dan label aktuator yang tampil di UI.
///
/// Semua label disimpan di satu tempat agar perubahan dari tim hardware cukup
/// dilakukan di sini. Hardware aktif memakai ADXL345 untuk kemiringan dan
/// getaran, serta LED Biru (`led_blue`) untuk indikator kondisi AMAN.
abstract final class SensorLabels {
  static const String node = 'Node-01 · Miniatur Lereng';
  static const String tilt = 'ADXL345';
  static const String mpu = 'MPU-6050';
  static const String adxl = 'ADXL345';
  static const String moisture = 'Soil v1.2';
  static const String vibration = 'ADXL345';

  static const String ledAman = 'LED Biru';
  static const String ledWaspada = 'LED Kuning';
  static const String ledBahaya = 'LED Merah';
  static const String ledMati = 'LED Mati';
}
