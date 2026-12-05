/// Status bahaya yang dikirim firmware pada field `status`.
///
/// Aplikasi tidak pernah menghitung status dari ambang sensor. Nilai di luar
/// tiga status ini dianggap tidak ada data.
enum TerraStatus {
  aman('AMAN'),
  waspada('WASPADA'),
  bahaya('BAHAYA');

  const TerraStatus(this.label);

  /// Label yang tampil di UI.
  final String label;

  /// Membaca status secara defensif: trim, huruf besar, dan nilai tak dikenal
  /// menghasilkan `null`.
  static TerraStatus? parse(Object? value) {
    final raw = value?.toString().trim().toUpperCase();
    return switch (raw) {
      'AMAN' => TerraStatus.aman,
      'WASPADA' => TerraStatus.waspada,
      'BAHAYA' => TerraStatus.bahaya,
      _ => null,
    };
  }
}
