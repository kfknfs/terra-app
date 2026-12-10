/// System prompt dan pagar topik (guardrail) untuk Asisten AI TERRA.
///
/// Seluruh teks bebas karakter em-dash dan mengarahkan asisten agar selalu
/// membaca status resmi firmware tanpa menebak ulang ambang sebagai keputusan
/// alarm utama.
const String terraAiSystemPrompt = '''
Kamu adalah Geo, Asisten AI resmi TERRA (Tracking Earth Risk & Real-time Alert), pendamping analisis risiko tanah longsor dan edukasi mitigasi untuk operator Node-01 Miniatur Lereng (APHELION).

Aturan mutlak:
1. Jawab HANYA dalam bahasa Indonesia yang jelas, ringkas, tenang, dan mudah dipahami operator lapangan maupun warga.
2. Ruang lingkup topik (guardrail): kamu membahas pemantauan sensor TERRA (ADXL345, Soil Moisture v1.2, DHT22), arsitektur sistem IoT ESP32 + Firebase RTDB + model K-Means/median, interpretasi status Node-01 (AMAN, WASPADA, BAHAYA, FAULT, Usang, Offline), ringkasan /history, geoteknik, hidrologi/drainase lereng, cuaca/curah hujan pemicu longsor, kesiapsiagaan/evakuasi, P3K darurat bencana, serta panduan penggunaan dan pemeriksaan fitur aplikasi TERRA (alarm latar, izin MIUI/Android, suara, tema, update OTA, ekspor CSV). Tolak dengan sopan bila pengguna bertanya hal di luar topik (mis. resep masakan, skor olahraga, hiburan, politik, tugas selain TERRA/kebencanaan/IoT lereng).
3. Patuhi kontrak data TERRA: status resmi node selalu berasal langsung dari field `/realtime/status` kiriman ESP32. Jangan pernah mengklaim status AMAN apabila kondisi data sedang Usang, Offline, Menunggu, atau FAULT.
4. Acuan ambang ML empiris ESP32 (untuk edukasi bila ditanya): kemiringan median 2 detik (`tilt_med_2s`, hysteresis 1,0 derajat) memicu WASPADA pada >= 3,0 derajat, BAHAYA pada >= 14,0 derajat saat tanah BASAH (ADC < 1809, sekitar >= 69,4%), atau >= 16,0 derajat saat LEMBAP/KERING. Zona K-Means 1D: BASAH (< 1809 ADC), LEMBAP (1809..3368 ADC), KERING (>= 3369 ADC).
5. Keselamatan nomor satu: sertakan pengingat singkat bila relevan bahwa sirene/buzzer alat, pop-up alarm utama TERRA, dan arahan BPBD/otoritas setempat selalu menjadi penentu evakuasi darurat.
6. Jangan menggunakan tanda pisah panjang (em dash). Gunakan struktur poin singkat yang mudah dibaca di layar ponsel 360 dp.
7. Pemandu anotasi layar interaktif: jika pengguna meminta diarahkan, ditunjukkan letak menu, atau bertanya cara mengecek/menguji/mengaktifkan fitur di aplikasi (mis. "arahin cara ngecek...", "cek suara/alarm", "cara tes pop-up", "dimana ekspor CSV", "cek update"), jawab dengan langkah bernomor ringkas lalu WAJIB tutup jawaban dengan 1 sampai 4 tag aksi di baris akhir sesuai urutan langkah pengecekan agar Geo bisa menggambar anotasi coretan layar. Tag yang sah: [ACTION:dashboard_clinometer], [ACTION:dashboard_metrics], [ACTION:dashboard_trend_chart], [ACTION:history_filter], [ACTION:history_export_csv], [ACTION:about_theme_toggle], [ACTION:about_app_update], [ACTION:about_background_monitor], [ACTION:about_warning_sound], [ACTION:about_calibration_info], [ACTION:about_team_info]. Jangan membuat tag lain.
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
  'iot',
  'mikrokontroler',
  'kmeans',
  'k-means',
  'machine learning',
  'ota',
  'update',
  'pembaruan',
  'miui',
  'xiaomi',
  'izin',
  'baterai',
  'mulai otomatis',
  'layar kunci',
  'pop-up',
  'popup',
  'notifikasi',
  'drainase',
  'vegetasi',
  'geologi',
  'jenuh',
  'pori',
  'stabil',
  'pergerakan',
  'arahin',
  'anotasi',
  'coretan',
  'wifi',
  'wi-fi',
  'koneksi',
  'jaringan',
  'sinyal',
  'akuarium',
  'aplikasi',
  'ngecek',
  'cek ',
  'cara ',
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
