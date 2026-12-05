/// Skenario data tiruan untuk pengembangan tanpa hardware.
///
/// Hanya dipakai saat `AppConfig.useMock` aktif pada build debug.
enum MockScenario {
  aman('AMAN'),
  waspada('WASPADA'),
  bahaya('BAHAYA'),
  dataUsang('Data usang'),
  koneksiTerputus('Koneksi terputus'),
  menungguData('Menunggu data');

  const MockScenario(this.label);

  final String label;
}
