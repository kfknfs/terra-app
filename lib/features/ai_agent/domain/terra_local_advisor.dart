import '../../../core/config/threshold_config.dart';
import '../../../core/utils/number_format.dart';
import '../../about/domain/terra_project_info.dart';
import '../../dashboard/domain/realtime_telemetry.dart';
import '../../dashboard/domain/terra_status.dart';
import 'geo_actions.dart';
import 'terra_ai_models.dart';
import 'terra_ai_prompt.dart';

/// Balasan penasihat lokal beserta tombol aksi Geo yang menyertainya.
class TerraLocalReply {
  const TerraLocalReply({required this.text, this.actions = const []});

  final String text;
  final List<GeoAction> actions;
}

/// Penasihat lokal berbasis data sensor langsung & panduan mitigasi longsor.
///
/// Dipakai saat kunci Gemini API belum disuntikkan, perangkat offline, atau
/// permintaan ke cloud gagal agar Asisten TERRA tetap selalu bisa menjawab.
abstract final class TerraLocalAdvisor {
  static final RegExp _tourPattern = RegExp(
    r'\btur\b|panduan fitur|keliling aplikasi|kenalan fitur',
  );
  static final RegExp _guideVerb = RegExp(
    r'di ?mana|tunjuk|arah|letak|perlihat|ajar|anotasi|coret|cek|periksa|ngecek|'
    r'(bagaimana|gimana) cara|cara (mengekspor|ekspor|ganti|mengganti|'
    r'mengaktifkan|aktifkan|menyalakan|mematikan|tes|menguji|membaca|cek|memeriksa)',
  );

  static const List<(List<String>, GeoTargetId)> _guideKeywords = [
    (['klinometer', 'penampang', 'retakan'], GeoTargetId.dashboardClinometer),
    (
      ['data sensor', 'matriks', 'angka sensor', 'dht', 'roll', 'pitch', 'getaran'],
      GeoTargetId.dashboardMetrics,
    ),
    (['grafik', 'seismograf', 'tren'], GeoTargetId.dashboardTrendChart),
    (['filter', 'saring riwayat'], GeoTargetId.historyFilter),
    (['ekspor', 'csv', 'unduh riwayat'], GeoTargetId.historyExportCsv),
    (['tema', 'mode gelap', 'mode terang'], GeoTargetId.aboutThemeToggle),
    (['update', 'pembaruan', 'versi baru', 'ota'], GeoTargetId.aboutAppUpdate),
    (
      ['overlay', 'izin', 'pop-up', 'popup', 'latar', 'tes alarm', 'miui', 'baterai'],
      GeoTargetId.aboutBackgroundMonitor,
    ),
    (['suara', 'sirene', 'senyap'], GeoTargetId.aboutWarningSound),
    (['kalibrasi', 'ambang', 'k-means', 'kmeans', 'adc'], GeoTargetId.aboutCalibrationInfo),
    (['tim ', 'anggota', 'pengembang'], GeoTargetId.aboutTeamInfo),
  ];

  static bool _isTourRequest(String lower) => _tourPattern.hasMatch(lower);

  /// Mengambil daftar aksi anotasi Geo (maks 4 langkah) dari permintaan chat.
  static List<GeoAction> inferGuideActions(String question) {
    final lower = question.trim().toLowerCase();
    if (lower.isEmpty || !_guideVerb.hasMatch(lower)) {
      return const [];
    }
    final seen = <GeoTargetId>{};
    final actions = <GeoAction>[];
    for (final (words, target) in _guideKeywords) {
      if (words.any(lower.contains) && seen.add(target)) {
        actions.add(GeoAction.forTarget(target));
        if (actions.length >= 4) {
          break;
        }
      }
    }
    return List<GeoAction>.unmodifiable(actions);
  }

  /// Pertanyaan perkiraan atau cuaca butuh data prakiraan hujan.
  static bool needsWeatherForecast(String question) {
    final lower = question.trim().toLowerCase();
    if (!isTopicRelevantToTerra(lower)) {
      return false;
    }
    return _isForecastQuestion(lower);
  }

  static bool _isForecastQuestion(String lower) {
    return lower.contains('perkiraan') ||
        lower.contains('prakiraan') ||
        lower.contains('prediksi') ||
        lower.contains('ramalan') ||
        lower.contains('cuaca') ||
        lower.contains('besok') ||
        lower.contains('hari ini') ||
        lower.contains('nanti malam') ||
        lower.contains('akan longsor');
  }

  /// Seperti [respond], tetapi juga menyertakan tombol aksi Geo untuk tur
  /// fitur, petunjuk letak fitur, dan perkiraan kondisi lereng.
  static TerraLocalReply respondRich({
    required String question,
    required TerraSensorContext context,
  }) {
    final trimmed = question.trim();
    if (!isTopicRelevantToTerra(trimmed)) {
      return TerraLocalReply(
        text: respond(question: trimmed, context: context),
      );
    }
    final lower = trimmed.toLowerCase();

    if (_isTourRequest(lower)) {
      return TerraLocalReply(
        text:
            'Siap, kita keliling aplikasi lewat tur 4 langkah: klinometer, '
            'data sensor, grafik tren, lalu pemantauan latar. Ketuk tombol di '
            'bawah, aku yang menunjukkan.',
        actions: const [GeoAction.tourStart],
      );
    }

    final actions = inferGuideActions(trimmed);
    if (actions.isNotEmpty) {
      if (actions.length == 1) {
        final action = actions.first;
        return TerraLocalReply(
          text: '${action.calloutTitle}: ${action.calloutBody}\n\nKetuk tombol '
              'di bawah, aku tunjukkan posisinya di layar.',
          actions: actions,
        );
      }
      final summary = actions
          .asMap()
          .entries
          .map((e) => '${e.key + 1}. **${e.value.calloutTitle}**: ${e.value.calloutBody}')
          .join('\n');
      return TerraLocalReply(
        text: '$summary\n\nKetuk tombol di bawah agar Geo mengarahkanmu '
            'berurutan langsung di layar.',
        actions: actions,
      );
    }

    if (_asksActiveUser(lower)) {
      return TerraLocalReply(text: _buildActiveUserReply(context));
    }

    if (_asksTeamOrMember(lower)) {
      return TerraLocalReply(
        text: _buildTeamOrMemberReply(lower),
        actions: [GeoAction.forTarget(GeoTargetId.aboutTeamInfo)],
      );
    }

    if (_isForecastQuestion(lower)) {
      return _buildForecastAnalysis(context);
    }

    return TerraLocalReply(text: respond(question: trimmed, context: context));
  }

  static TerraLocalReply _buildForecastAnalysis(TerraSensorContext context) {
    final condition = context.condition;
    final t = context.telemetry;
    final forecast = context.weather;
    final analysis = context.analyzeTrend();
    final recent = context.recentHistory24h();

    final rainLine = forecast != null
        ? forecast.summaryLine
        : 'Prakiraan hujan belum tersedia (offline atau izin lokasi ditolak).';

    if (!condition.isLive || t == null || t.isSensorFault) {
      return TerraLocalReply(
        text:
            '**Perkiraan hari ini belum bisa dinilai**\n\n'
            'Data live Node-01 sedang tidak valid (${condition.heroTitle}), '
            'jadi lereng tidak boleh dianggap aman.\n\n'
            '$rainLine\n\n'
            'Periksa listrik dan Wi-Fi ESP32, lalu tanya lagi setelah data '
            'masuk. Alarm utama TERRA dan arahan BPBD tetap jadi acuan.',
        actions: [GeoAction.forTarget(GeoTargetId.dashboardClinometer)],
      );
    }

    var bahayaCount = 0;
    var waspadaCount = 0;
    for (final entry in recent) {
      if (entry.statusBaru == TerraStatus.bahaya) {
        bahayaCount++;
      } else if (entry.statusBaru == TerraStatus.waspada) {
        waspadaCount++;
      }
    }

    final status = condition.status;
    var score = 0;
    if (analysis.isAvailable) {
      if (analysis.tiltDirection == TrendDirection.naik) {
        score++;
      }
      if (analysis.moistureDirection == TrendDirection.naik) {
        score++;
      }
      final margin = analysis.marginToWaspada;
      if (margin != null && margin >= 0 && margin < 1.5) {
        score++;
      }
    }
    if ((t.moisture ?? 0) >= ThresholdConfig.moistureBahaya) {
      score++;
    }
    if (forecast != null && forecast.hasRainRisk) {
      score += forecast.rainIntensityLabel == 'lebat' ? 2 : 1;
    }
    if (bahayaCount > 0) {
      score++;
    }

    final String outlook;
    if (status == TerraStatus.bahaya) {
      outlook = 'Tinggi (status BAHAYA sedang aktif)';
    } else if (status == TerraStatus.waspada) {
      outlook = score >= 2
          ? 'Tinggi (WASPADA dengan tanda memburuk)'
          : 'Perlu pantauan (WASPADA aktif)';
    } else if (score >= 3) {
      outlook = 'Tinggi (AMAN saat ini, tetapi beberapa tanda menekan lereng)';
    } else if (score >= 1) {
      outlook = 'Perlu pantauan';
    } else {
      outlook = 'Rendah';
    }

    final buffer = StringBuffer()
      ..writeln('**Perkiraan kondisi lereng hari ini**')
      ..writeln()
      ..writeln(
        'Sekarang: ${_shortStatusHeadline(context)}. '
        '${_formatTelemetrySnapshot(t)}',
      );
    if (analysis.isAvailable) {
      buffer.writeln(
        'Tren ${formatDurationId(analysis.span)} terakhir: sudut '
        '${TerraTrendAnalysis.directionLabel(analysis.tiltDirection)}, '
        'kelembapan tanah '
        '${TerraTrendAnalysis.directionLabel(analysis.moistureDirection)}. '
        'Sisa ke WASPADA ${formatAngle(analysis.marginToWaspada)}, '
        'ke BAHAYA ${formatAngle(analysis.marginToBahaya)}.',
      );
    } else {
      buffer.writeln('Tren sensor belum cukup panjang untuk dibaca.');
    }
    buffer
      ..writeln(
        'Riwayat 24 jam: ${recent.length} perubahan '
        '(BAHAYA ${bahayaCount}x, WASPADA ${waspadaCount}x).',
      )
      ..writeln(rainLine)
      ..writeln()
      ..writeln('Prospek risiko: **$outlook**')
      ..writeln()
      ..write(
        'Ini estimasi dari data sensor dan cuaca, bukan prediksi pasti. '
        'Alarm utama TERRA, sirene alat, dan arahan BPBD tetap penentu '
        'evakuasi.',
      );

    final actions = <GeoAction>[
      GeoAction.forTarget(GeoTargetId.dashboardTrendChart),
      GeoAction.forTarget(GeoTargetId.dashboardClinometer),
      if (!outlook.startsWith('Rendah'))
        GeoAction.forTarget(GeoTargetId.aboutBackgroundMonitor),
    ];
    return TerraLocalReply(text: buffer.toString(), actions: actions);
  }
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
    if (_asksActiveUser(lower)) {
      return _buildActiveUserReply(context);
    }
    if (_asksTeamOrMember(lower)) {
      return _buildTeamOrMemberReply(lower);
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

  static bool _asksActiveUser(String lower) {
    return lower.contains('aku siapa') ||
        lower.contains('siapa aku') ||
        lower.contains('saya siapa') ||
        lower.contains('siapa saya') ||
        lower.contains('akun saya') ||
        lower.contains('profil saya') ||
        lower.contains('email saya');
  }

  static bool _asksTeamOrMember(String lower) {
    if (TerraProjectInfo.findMemberInText(lower) != null) {
      return true;
    }
    return lower.contains('siapa yang buat') ||
        lower.contains('siapa pembuat') ||
        lower.contains('dibuat oleh') ||
        lower.contains('tim pengembang') ||
        lower.contains('anggota') ||
        lower.contains('kelompok') ||
        lower.contains('aphelion') ||
        lower.contains('dosen') ||
        lower.contains('liliek');
  }

  static String _buildActiveUserReply(TerraSensorContext context) {
    if (!context.hasActiveUser) {
      return 'Kamu sedang menggunakan aplikasi TERRA. Detail nama atau email akun '
          'belum terbaca saat ini.';
    }
    final name = context.activeUserName?.trim() ?? '';
    final email = context.activeUserEmail?.trim() ?? '';
    final matched =
        TerraProjectInfo.findMemberInText(name) ??
        TerraProjectInfo.findMemberInText(email);
    final identity = name.isNotEmpty ? name : email;
    final emailSuffix = email.isNotEmpty && email != identity ? ' ($email)' : '';
    final roleLine = matched != null
        ? '\n\nKamu juga tercatat sebagai anggota ${TerraProjectInfo.groupName} '
            '${TerraProjectInfo.className} dengan peran **${matched.role}**.'
        : '';
    return 'Kamu sedang login ke TERRA sebagai **$identity**$emailSuffix.$roleLine';
  }

  static String _buildTeamOrMemberReply(String lower) {
    final member = TerraProjectInfo.findMemberInText(lower);
    if (member != null) {
      return '**${member.name}** adalah anggota **${TerraProjectInfo.groupName}** '
          'kelas ${TerraProjectInfo.className} (${TerraProjectInfo.programStudy}, '
          '${TerraProjectInfo.institution}) dengan peran **${member.role}** '
          'dalam pengembangan sistem TERRA.';
    }
    return 'Aplikasi dan sistem IoT TERRA dikembangkan oleh '
        '**${TerraProjectInfo.groupName}** kelas ${TerraProjectInfo.className}, '
        '${TerraProjectInfo.programStudy} ${TerraProjectInfo.institution} '
        '(Dosen pengampu: ${TerraProjectInfo.lecturer}):\n\n'
        '${TerraProjectInfo.formattedTeamList()}';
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
