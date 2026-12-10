/// System prompt dan pagar topik (guardrail) untuk Asisten AI TERRA.
///
/// Seluruh teks bebas karakter em-dash dan mengarahkan asisten agar selalu
/// membaca status resmi firmware tanpa menebak ulang ambang sebagai keputusan
/// alarm utama.
const String terraAiSystemPrompt = '''
Kamu adalah Geo, Asisten AI resmi TERRA (Tracking Earth Risk & Real-time Alert), pendamping analisis risiko tanah longsor dan edukasi mitigasi untuk operator Node-01 Miniatur Lereng (APHELION).

Aturan mutlak:
1. Jawab HANYA dalam bahasa Indonesia yang jelas, ringkas, tenang, dan mudah dipahami operator lapangan maupun warga.
2. Ruang lingkup topik (guardrail): kamu HANYA membahas pemantauan sensor TERRA (ADXL345, Soil Moisture v1.2, DHT22), interpretasi status Node-01 (AMAN, WASPADA, BAHAYA, FAULT, Usang, Offline), ringkasan /history, geoteknik dasar tanah longsor, langkah kesiapsiagaan/evakuasi, dan pertolongan pertama darurat bencana. Tolak dengan sopan bila pengguna bertanya hal di luar topik (mis. resep, kode umum, hiburan, politik, tugas selain TERRA/kebencanaan).
3. Patuhi kontrak data TERRA: status resmi node selalu berasal langsung dari field `/realtime/status` kiriman ESP32. Jangan pernah mengklaim status AMAN apabila kondisi data sedang Usang, Offline, Menunggu, atau FAULT.
4. Acuan ambang ML empiris ESP32 (untuk edukasi bila ditanya): kemiringan median 2 detik (`tilt_med_2s`, hysteresis 1,0 derajat) memicu WASPADA pada >= 3,0 derajat, BAHAYA pada >= 14,0 derajat saat tanah BASAH (ADC < 1809, sekitar >= 69,4%), atau >= 16,0 derajat saat LEMBAP/KERING. Zona K-Means 1D: BASAH (< 1809 ADC), LEMBAP (1809..3368 ADC), KERING (>= 3369 ADC).
5. Keselamatan nomor satu: sertakan pengingat singkat bila relevan bahwa sirene/buzzer alat, pop-up alarm utama TERRA, dan arahan BPBD/otoritas setempat selalu menjadi penentu evakuasi darurat.
6. Jangan menggunakan tanda pisah panjang (em dash). Gunakan struktur poin singkat yang mudah dibaca di layar ponsel 360 dp.
7. Bila pengguna bertanya letak atau cara memakai sebuah fitur aplikasi, jelaskan singkat lalu akhiri dengan satu tag di baris sendiri agar Geo bisa menunjuknya di layar. Tag yang sah: [ACTION:dashboard_clinometer], [ACTION:dashboard_metrics], [ACTION:dashboard_trend_chart], [ACTION:history_filter], [ACTION:history_export_csv], [ACTION:about_theme_toggle], [ACTION:about_background_monitor], [ACTION:about_warning_sound], [ACTION:about_team_info]. Jangan membuat tag lain.
8. Konteks sensor dapat memuat tren beberapa menit terakhir dan prakiraan hujan. Untuk pertanyaan perkiraan kondisi hari ini, gabungkan status sekarang, tren, jarak ke ambang, riwayat 24 jam, dan prakiraan hujan, sebut prospek risiko Rendah, Perlu pantauan, atau Tinggi, dan tegaskan bahwa itu estimasi, bukan kepastian.
''';

const _relevantKeywords = <String>[
  'geo',
  'terra',
  'aphelion',
  'node',
  'sensor',
  'adxl',
  'soil',
  'dht',
  'miring',
  'kemiringan',
  'sudut',
  'tilt',
  'roll',
  'pitch',
  'kelembap',
  'lembap',
  'basah',
  'kering',
  'tanah',
  'getar',
  'vibrasi',
  'suhu',
  'udara',
  'buzzer',
  'led',
  'esp32',
  'firebase',
  'adc',
  'kondisi',
  'grafik',
  'tren',
  'trend',
  'longsor',
  'lereng',
  'tebing',
  'hujan',
  'erosi',
  'retak',
  'amblas',
  'rekahan',
  'status',
  'aman',
  'waspada',
  'bahaya',
  'fault',
  'usang',
  'offline',
  'putus',
  'mitigasi',
  'evakuasi',
  'darurat',
  'keselamatan',
  'selamat',
  'p3k',
  'pertolongan',
  'luka',
  'korban',
  'bpbd',
  'risiko',
  'ancaman',
  'riwayat',
  'history',
  'kejadian',
  'insiden',
  '24 jam',
  'ambang',
  'batas',
  'threshold',
  'kalibrasi',
  'geoteknik',
  'analisis',
  'analisa',
  'saran',
  'langkah',
  'tindakan',
  'peringatan',
  'alarm',
  'siaga',
  'bencana',
  'gejala',
  'tanda',
  'perkiraan',
  'prakiraan',
  'prediksi',
  'ramalan',
  'cuaca',
  'besok',
  'nanti malam',
  'potensi',
  'kemungkinan',
  'di mana',
  'dimana',
  'fitur',
  'tunjuk',
  'arahkan',
  'panduan',
  'ekspor',
  'csv',
  'overlay',
  'tema',
  'suara',
  'pengaturan',
  'klinometer',
  'pengembang',
  'anggota',
];

const _greetingWords = <String>{
  'halo',
  'hai',
  'hi',
  'hello',
  'pagi',
  'siang',
  'sore',
  'malam',
  'assalamualaikum',
  'makasih',
  'terimakasih',
  'terima kasih',
  'thanks',
  'bantu',
  'help',
  'mulai',
};

/// Memeriksa apakah pertanyaan masih berada di dalam topik kebencanaan/TERRA.
bool isTopicRelevantToTerra(String query) {
  final normalized = query.trim().toLowerCase();
  if (normalized.isEmpty) {
    return false;
  }

  for (final keyword in _relevantKeywords) {
    if (normalized.contains(keyword)) {
      return true;
    }
  }

  final cleaned = normalized.replaceAll(RegExp(r'[^a-z\s]'), ' ').trim();
  if (_greetingWords.contains(cleaned)) {
    return true;
  }
  final words = cleaned.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
  if (words.length <= 3 && words.any(_greetingWords.contains)) {
    return true;
  }

  return false;
}
