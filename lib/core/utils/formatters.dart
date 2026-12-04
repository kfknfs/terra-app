import '../../data/models/reading.dart';

/// Fungsi pemformatan nilai sensor dan waktu untuk tampilan TERRA.
///
/// Seluruh fungsi bersifat murni agar mudah diuji unit.

/// Memformat angka desimal dengan tanda koma sesuai gaya bahasa Indonesia.
String formatDesimal(double nilai, int digit) {
  final normalized = nilai == 0 ? 0.0 : nilai;
  return normalized.toStringAsFixed(digit).replaceAll('.', ',');
}

/// Memformat sudut kemiringan (`roll` / `pitch`) dengan 1 angka desimal.
String formatSudut(double? nilai) {
  if (nilai == null || !nilai.isFinite) {
    return '-';
  }
  return '${formatDesimal(nilai, 1)}°';
}

/// Memformat kelembapan tanah dalam persen dengan 1 angka desimal.
String formatPersen(double? nilai) {
  if (nilai == null || !nilai.isFinite) {
    return '-';
  }
  return '${formatDesimal(nilai, 1)}%';
}

/// Memformat nilai getaran dari [Reading].
///
/// Jika `vibrationDelta` tersedia, tampilkan intensitas dalam satuan `g`
/// (2 angka desimal). Jika hanya `vibration` biner (0/1) yang tersedia,
/// tampilkan status `Tenang` atau `Terdeteksi` tanpa mengarang nilai `g`.
String formatGetaran(Reading? reading) {
  if (reading == null) {
    return '-';
  }

  final delta = reading.vibrationDelta;
  if (delta != null && delta.isFinite) {
    return '${formatDesimal(delta, 2)} g';
  }

  final vib = reading.vibration;
  if (vib == null || !vib.isFinite) {
    return '-';
  }
  if (vib == 0) {
    return 'Tenang';
  }
  if (vib == 1) {
    return 'Terdeteksi';
  }
  return '${formatDesimal(vib, 2)} g';
}

/// Memformat epoch milidetik menjadi jam lokal `HH:mm:ss`.
String formatJamMenitDetik(int? timestampMs) {
  if (timestampMs == null || timestampMs <= 0) {
    return '-';
  }
  final waktu = DateTime.fromMillisecondsSinceEpoch(timestampMs).toLocal();
  final jam = waktu.hour.toString().padLeft(2, '0');
  final menit = waktu.minute.toString().padLeft(2, '0');
  final detik = waktu.second.toString().padLeft(2, '0');
  return '$jam:$menit:$detik';
}

/// Mengambil satu huruf inisial kapital untuk avatar pengguna.
String inisialPengguna(String namaTampilan) {
  final bersih = namaTampilan.trim();
  if (bersih.isEmpty) {
    return '?';
  }
  return bersih.substring(0, 1).toUpperCase();
}
