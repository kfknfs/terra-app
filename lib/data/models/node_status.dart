/// Status bahaya lereng yang dihitung oleh firmware ESP32.
///
/// Aplikasi tidak boleh menghitung status ini dari ambang batas angka sensor.
enum NodeStatus { aman, waspada, bahaya }

/// Mengubah nilai mentah `status` dari Firebase menjadi [NodeStatus].
///
/// Nilai selain `AMAN`, `WASPADA`, atau `BAHAYA` (setelah trim dan huruf besar)
/// menghasilkan `null` agar diperlakukan sebagai tidak ada data valid.
NodeStatus? parseNodeStatus(Object? raw) {
  if (raw is! String) {
    return null;
  }

  return switch (raw.trim().toUpperCase()) {
    'AMAN' => NodeStatus.aman,
    'WASPADA' => NodeStatus.waspada,
    'BAHAYA' => NodeStatus.bahaya,
    _ => null,
  };
}

/// Teks tampilan untuk setiap level [NodeStatus].
///
/// Seluruh kalimat sengaja bebas dari angka ambang batas agar tetap akurat
/// baik saat firmware memakai threshold kalibrasi maupun model ML.
extension NodeStatusInfo on NodeStatus {
  String get label {
    return switch (this) {
      NodeStatus.aman => 'AMAN',
      NodeStatus.waspada => 'WASPADA',
      NodeStatus.bahaya => 'BAHAYA',
    };
  }

  String get deskripsiHero {
    return switch (this) {
      NodeStatus.aman =>
        'Lereng dalam kondisi stabil. Tidak ada tanda pergerakan yang berbahaya.',
      NodeStatus.waspada =>
        'Terdeteksi tanda perubahan kondisi lereng. Pantau dan siap evakuasi.',
      NodeStatus.bahaya =>
        'Kondisi lereng berbahaya. Segera jauhi area lereng.',
    };
  }

  String get artiSingkat {
    return switch (this) {
      NodeStatus.aman => 'Lereng dalam kondisi stabil.',
      NodeStatus.waspada =>
        'Ada tanda perubahan pada lereng. Pantau dan siap evakuasi.',
      NodeStatus.bahaya => 'Kondisi berbahaya. Segera jauhi area lereng.',
    };
  }
}
