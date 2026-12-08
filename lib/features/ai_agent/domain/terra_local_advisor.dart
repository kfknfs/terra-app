import '../../../core/config/threshold_config.dart';
import '../../../core/utils/number_format.dart';
import '../../dashboard/domain/realtime_telemetry.dart';
import '../../dashboard/domain/terra_status.dart';
import 'terra_ai_models.dart';
import 'terra_ai_prompt.dart';

/// Penasihat lokal berbasis data sensor langsung & panduan mitigasi longsor.
///
/// Dipakai saat kunci Gemini API belum disuntikkan, perangkat offline, atau
/// permintaan ke cloud gagal agar Asisten TERRA tetap selalu bisa menjawab.
abstract final class TerraLocalAdvisor {
  static String respond({
    required String question,
    required TerraSensorContext context,
  }) {
    final trimmed = question.trim();
    if (!isTopicRelevantToTerra(trimmed)) {
      return 'Saya hanya dapat membantu topik pemantauan lereng TERRA, analisis '
          'sensor (ADXL345, Soil Moisture, DHT22), riwayat kejadian, dan '
          'kesiapsiagaan darurat tanah longsor.\n\n'
          'Silakan tanyakan misalnya kondisi Node-01 saat ini, langkah mitigasi '
          'evakuasi, atau arti ambang batas sensor.';
    }

    final lower = trimmed.toLowerCase();

    if (_isPureGreeting(lower)) {
      return _buildGreeting(context);
    }
    if (lower.contains('apa itu terra')) {
      return 'TERRA (Tracking Earth Risk & Real-time Alert) adalah sistem '
          'pemantauan lereng longsor berbasis IoT (ESP32, ADXL345, Soil Moisture, '
          'DHT22, dan Firebase RTDB) yang memberi peringatan status AMAN, '
          'WASPADA, dan BAHAYA secara real-time.\n\n'
          'Kondisi saat ini: ${_shortStatusHeadline(context)}.';
    }
    if (_asksHistory(lower)) {
      return _buildHistorySummary(context);
    }
    if (_asksThresholdsOrSensors(lower)) {
      return _buildThresholdExplanation(context);
    }
    if (_asksFirstAidOrSigns(lower)) {
      return _buildSignsAndFirstAid(context);
    }
    if (_asksMitigation(lower)) {
      return _buildMitigationGuide(context);
    }
    return _buildConditionAnalysis(context);
  }

  static bool _isPureGreeting(String lower) {
    final cleaned = lower.replaceAll(RegExp(r'[^a-z\s]'), ' ').trim();
    const greetings = {'halo', 'hai', 'hi', 'hello', 'pagi', 'siang', 'sore', 'malam', 'assalamualaikum', 'help', 'bantu', 'mulai'};
    if (greetings.contains(cleaned)) {
      return true;
    }
    const thanks = {'terima kasih', 'terimakasih', 'makasih', 'thanks'};
    return thanks.contains(cleaned);
  }

  static bool _asksHistory(String lower) {
    return lower.contains('riwayat') ||
        lower.contains('history') ||
        lower.contains('24 jam') ||
        lower.contains('insiden') ||
        lower.contains('frekuensi');
  }

  static bool _asksThresholdsOrSensors(String lower) {
    return lower.contains('ambang') ||
        lower.contains('batas') ||
        lower.contains('threshold') ||
        lower.contains('kalibrasi') ||
        lower.contains('adxl') ||
        lower.contains('dht') ||
        lower.contains('adc') ||
        lower.contains('k-means') ||
        lower.contains('cara kerja sensor') ||
        lower.contains('arti sensor');
  }

  static bool _asksFirstAidOrSigns(String lower) {
    return lower.contains('p3k') ||
        lower.contains('pertolongan pertama') ||
        lower.contains('luka') ||
        lower.contains('gejala') ||
        lower.contains('tanda longsor') ||
        lower.contains('ciri');
  }

  static bool _asksMitigation(String lower) {
    return lower.contains('mitigasi') ||
        lower.contains('evakuasi') ||
        lower.contains('langkah') ||
        lower.contains('apa yang harus') ||
        lower.contains('tindakan') ||
        lower.contains('selamat');
  }

  static String _buildGreeting(TerraSensorContext context) {
    final summary = _shortStatusHeadline(context);
    return 'Halo, saya Geo, Asisten TERRA siap membantu membaca kondisi '
        'Node-01 dan panduan mitigasi longsor.\n\n'
        'Ringkasan saat ini: $summary.\n'
        'Kamu bisa menanyakan analisis sensor terkini, langkah evakuasi, '
        'riwayat 24 jam, atau arti ambang bahaya.';
  }

  static String _buildConditionAnalysis(TerraSensorContext context) {
    final condition = context.condition;
    final t = context.telemetry;

    if (condition.isOffline) {
      return 'Koneksi ke Firebase RTDB sedang terputus, sehingga status tidak '
          'boleh dianggap AMAN.\n\n'
          'Data tersimpan terakhir: ${_formatTelemetrySnapshot(t)}\n'
          'Langkah cepat:\n'
          '1. Cek koneksi internet ponsel dan nyala Wi-Fi ESP32 di lapangan.\n'
          '2. Dengarkan apakah buzzer pada kotak alat berbunyi sebagai acuan darurat.';
    }

    if (condition.isWaiting || t == null) {
      return 'Aplikasi masih menunggu pembacaan valid pertama dari Node-01.\n\n'
          'Selama data live belum masuk:\n'
          '1. Pastikan catu daya ESP32 menyala dan LCD/Serial menunjukkan koneksi Firebase OK.\n'
          '2. Tetap waspada bila kondisi lapangan sedang hujan deras atau muncul retakan tanah.';
    }

    if (t.isSensorFault) {
      return 'Node-01 melaporkan kondisi FAULT (gangguan sensor pada perangkat keras).\n\n'
          'Data sensor terbaca: ${_formatTelemetrySnapshot(t)}\n'
          'Langkah yang disarankan:\n'
          '1. Jangan menganggap lereng aman karena pembacaan sensor terputus.\n'
          '2. Periksa kabel Soft-I2C ADXL345 (GPIO 13/23) dan probe Soil Moisture (GPIO 35).\n'
          '3. Pantau lereng secara visual jika cuaca hujan.';
    }

    if (condition.isStale) {
      return 'Data Node-01 berstatus DATA USANG (${formatRelative(context.dataAge)}, melewati 10 detik), sehingga status tidak boleh diperlakukan sebagai AMAN.\n\n'
          'Pembacaan terakhir yang tercatat: ${_formatTelemetrySnapshot(t)}\n'
          'Segera periksa pasokan listrik ESP32 serta jaringan Wi-Fi node di lokasi.';
    }

    final status = condition.status;
    final metrics = _formatTelemetrySnapshot(t);
    return switch (status) {
      TerraStatus.bahaya =>
        'PERINGATAN DARURAT: status resmi Node-01 saat ini adalah BAHAYA.\n\n'
            'Pembacaan langsung:\n$metrics\n\n'
            'Prioritas tindakan sekarang:\n'
            '1. Segera jauhi kaki lereng dan area rawan longsor menuju titik kumpul aman.\n'
            '2. Jangan kembali mengambil barang di zona bahaya dan utamakan sirene alat serta arahan BPBD.',
      TerraStatus.waspada =>
        'Status resmi Node-01 saat ini adalah WASPADA (deteksi perubahan awal pada lereng).\n\n'
            'Pembacaan langsung:\n$metrics\n\n'
            'Tindakan yang disarankan:\n'
            '1. Tingkatkan kewaspadaan, terutama bila kelembapan tanah terus naik atau hujan berlangsung lama.\n'
            '2. Siapkan tas siaga, rute evakuasi terpendek, dan pantau perubahan sudut secara berkala.',
      TerraStatus.aman =>
        'Status resmi Node-01 saat ini adalah AMAN berdasarkan field `/realtime/status` dari ESP32.\n\n'
            'Pembacaan langsung:\n$metrics\n\n'
            'Meski kondisi terpantau stabil, tetap perhatikan kondisi fisik lereng saat hujan deras berkepanjangan.',
      null =>
        'Status resmi belum terbaca dengan jelas. Periksa kembali koneksi Node-01 pada Dashboard.',
    };
  }

  static String _buildMitigationGuide(TerraSensorContext context) {
    final status = context.condition.isLive ? context.condition.status : null;
    if (status == TerraStatus.bahaya) {
      return 'Langkah darurat status BAHAYA (evakuasi segera):\n\n'
          '1. Hentikan aktivitas di sekitar lereng dan menjauh ke dataran stabil atau bangunan tinggi yang kokoh.\n'
          '2. Jauhi alur sungai/lembah karena berisiko membawa material longsoran susulan dan banjir bandang.\n'
          '3. Hubungi perangkat desa, relawan, atau BPBD setempat dan pastikan tidak ada warga tertinggal.\n'
          '4. Tunggu hingga otoritas menyatakan kondisi stabil sebelum memeriksa kembali area node.';
    }
    if (status == TerraStatus.waspada) {
      return 'Panduan kesiapsiagaan status WASPADA:\n\n'
          '1. Pantau tren kemiringan dan kelembapan tanah serta amati suara gemuruh, retakan baru, atau air keruh dari tebing.\n'
          '2. Siapkan dokumen penting, senter, obat pribadi, dan jalur evakuasi menjauhi arah luncuran tanah.\n'
          '3. Hindari tidur atau berkumpul di ruangan yang menempel langsung pada tebing.\n'
          '4. Jika buzzer berbunyi kontinu atau aplikasi masuk status BAHAYA, langsung lakukan evakuasi penuh.';
    }
    return 'Panduan mitigasi & kesiapsiagaan lereng (status ${_shortStatusHeadline(context)}):\n\n'
        '1. Sebelum hujan deras: jaga saluran drainase tidak tersumbat agar tekanan air pori tanah tidak menumpuk.\n'
        '2. Saat curah hujan tinggi: cek tanda fisik (retakan memanjang, pohon/tiang miring, rembesan air keruh).\n'
        '3. Pastikan izin Notifikasi dan Pop-Up Latar Belakang TERRA aktif agar alarm BAHAYA tetap muncul.';
  }

  static String _buildSignsAndFirstAid(TerraSensorContext context) {
    return 'Tanda awal tanah longsor di lapangan dan pertolongan pertama:\n\n'
        'Gejala fisik yang perlu diwaspadai:\n'
        '1. Muncul retakan tanah baru, tanah amblas, atau pintu/jendela rumah tiba-tiba sulit ditutup.\n'
        '2. Pohon, pagar, atau tiang listrik mulai condong dan air mata air/sungai berubah keruh bercampur lumpur.\n'
        '3. Terdengar suara gemuruh atau gesekan tanah/batuan dari arah lereng.\n\n'
        'Pertolongan pertama darurat bila ada korban:\n'
        '1. Pastikan lokasi benar-benar bebas longsor susulan sebelum mendekat.\n'
        '2. Jangan menarik korban secara paksa bila tertimbun sebagian; bersihkan jalan napas (mulut/hidung) terlebih dulu.\n'
        '3. Hentikan perdarahan dengan kain bersih dan segera hubungi layanan medis darurat / BPBD.\n\n'
        'Catatan: keputusan evakuasi selalu mengutamakan alarm utama TERRA dan petugas lapangan.';
  }

  static String _buildThresholdExplanation(TerraSensorContext context) {
    final t = context.telemetry;
    final currentText = t == null
        ? 'Belum ada pembacaan sensor live saat ini.'
        : 'Data Anda sekarang: ${_formatTelemetrySnapshot(t)}.';

    return 'Sensor dan ambang batas kalibrasi empiris ESP32 (ML akuarium 8 Des 2026):\n\n'
        '1. Kemiringan ADXL345 (`tilt_med_2s`, median 2 detik dengan hysteresis turun ${formatNumber(ThresholdConfig.tiltHysteresis)}°):\n'
        '   - WASPADA: >= ${formatNumber(ThresholdConfig.tiltWaspada)}°\n'
        '   - BAHAYA saat tanah BASAH: >= ${formatNumber(ThresholdConfig.tiltBahaya)}°\n'
        '   - BAHAYA saat tanah LEMBAP/KERING: >= ${formatNumber(ThresholdConfig.tiltBahayaNormal)}°\n'
        '2. Kelembapan Tanah K-Means 1D (ADC 4095 kering .. 800 basah):\n'
        '   - KERING: ADC >= ${ThresholdConfig.soilLembapMaxAdc} (< ${formatNumber(ThresholdConfig.moistureWaspada)}%)\n'
        '   - LEMBAP: ${ThresholdConfig.soilBasahMaxAdc}..${ThresholdConfig.soilLembapMaxAdc - 1} ADC (${formatNumber(ThresholdConfig.moistureWaspada)}%..${formatNumber(ThresholdConfig.moistureBahaya)}%)\n'
        '   - BASAH: ADC < ${ThresholdConfig.soilBasahMaxAdc} (>= ${formatNumber(ThresholdConfig.moistureBahaya)}%)\n'
        '3. DHT22 (`air_temp` & `air_humidity`): info pendukung kondisi mikroklimat udara.\n\n'
        '$currentText';
  }

  static String _buildHistorySummary(TerraSensorContext context) {
    final recent = context.recentHistory24h();
    if (recent.isEmpty) {
      return 'Ringkasan riwayat 24 jam (/history):\n\n'
          'Belum tercatat perubahan status pada 24 jam terakhir. '
          'Tab Riwayat hanya mencatat setiap perpindahan status (AMAN, WASPADA, BAHAYA).';
    }

    var bahayaCount = 0;
    var waspadaCount = 0;
    var amanCount = 0;
    for (final entry in recent) {
      switch (entry.statusBaru) {
        case TerraStatus.bahaya:
          bahayaCount++;
        case TerraStatus.waspada:
          waspadaCount++;
        case TerraStatus.aman:
          amanCount++;
      }
    }

    final latest = recent.first;
    final triggerText = latest.pemicu != null ? ' (${latest.pemicu})' : '';
    return 'Ringkasan riwayat 24 jam terakhir (${recent.length} transisi):\n\n'
        '- BAHAYA: ${bahayaCount}x\n'
        '- WASPADA: ${waspadaCount}x\n'
        '- AMAN: ${amanCount}x\n\n'
        'Perubahan terbaru pada ${formatClock(latest.timestampDate)}: '
        '${latest.transitionLabel} menjadi ${latest.statusBaru.label}$triggerText.';
  }

  static String _shortStatusHeadline(TerraSensorContext context) {
    if (context.telemetry?.isSensorFault == true) {
      return 'FAULT (gangguan sensor)';
    }
    if (!context.condition.isLive) {
      return context.condition.heroTitle;
    }
    return '${context.condition.heroTitle} (Live)';
  }

  static String _formatTelemetrySnapshot(RealtimeTelemetry? t) {
    if (t == null) {
      return '-';
    }
    final tiltStr = formatAngle(t.effectiveTilt);
    final medStr = t.tiltMed2s != null
        ? ' (median 2 dtk ${formatAngle(t.tiltMed2s)})'
        : '';
    final zoneStr = t.soilZone != null ? ' [${t.soilZone!.wireValue}]' : '';
    return 'Kemiringan $tiltStr$medStr, Kelembapan Tanah ${formatPercent(t.moisture)}$zoneStr, '
        'Getaran ${formatGram(t.vibrationGrams)}, Udara ${formatTemperature(t.airTemp)} / '
        '${formatRelativeHumidity(t.airHumidity)}.';
  }
}
