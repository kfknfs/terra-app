import 'dart:math' as math;

/// Pemformatan angka, waktu, dan tanggal berbahasa Indonesia.
///
/// Memakai implementasi kecil ini agar tidak menambah dependensi `intl` untuk
/// kebutuhan Dashboard saat ini.

const _bulan = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

String _groupThousands(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

/// Angka dengan pemisah ribuan titik dan desimal koma.
///
/// Nilai null, NaN, atau tak hingga ditampilkan sebagai tanda "-".
String formatNumber(double? value, {int decimals = 1, String unit = ''}) {
  if (value == null || !value.isFinite) {
    return '-';
  }

  final threshold = 0.5 * math.pow(10, -decimals);
  final normalized = value.abs() < threshold ? 0.0 : value;
  final negative = normalized < 0;
  final fixed = normalized.abs().toStringAsFixed(decimals);
  final parts = fixed.split('.');
  final grouped = _groupThousands(parts.first);
  final decimal = parts.length > 1 ? ',${parts[1]}' : '';

  return '${negative ? '-' : ''}$grouped$decimal$unit';
}

String formatAngle(double? value) => formatNumber(value, unit: '°');

String formatPercent(double? value) => formatNumber(value, unit: '%');

String formatGram(double? value) =>
    formatNumber(value, decimals: 2, unit: ' g');

String formatTemperature(double? value) =>
    formatNumber(value, decimals: 1, unit: '°C');

/// Kelembapan udara relatif (`71% RH` untuk bilangan bulat, `71,4% RH` untuk desimal).
String formatRelativeHumidity(double? value) {
  if (value == null || !value.isFinite) {
    return '-';
  }
  if ((value - value.roundToDouble()).abs() < 0.05) {
    return '${value.round()}% RH';
  }
  return formatNumber(value, decimals: 1, unit: '% RH');
}

/// Latensi dalam milidetik, atau "-" bila tidak tersedia.
String formatLatency(Duration? latency) {
  if (latency == null || latency.isNegative) {
    return '-';
  }

  final milliseconds = latency.inMilliseconds;
  if (milliseconds < 1000) {
    return '${_groupThousands(milliseconds.toString())} ms';
  }

  return '${formatNumber(milliseconds / 1000, decimals: 1)} dtk';
}

/// Jam lokal dengan atau tanpa detik, misalnya `14:32:07`.
String formatClock(DateTime? dateTime, {bool withSeconds = true}) {
  if (dateTime == null) {
    return '-';
  }

  final local = dateTime.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  if (!withSeconds) {
    return '$hour:$minute';
  }
  final second = local.second.toString().padLeft(2, '0');
  return '$hour:$minute:$second';
}

/// Usia data dalam bahasa manusia, misalnya `1 dtk lalu` atau `3 mnt lalu`.
String formatRelative(Duration? age) {
  if (age == null) {
    return '-';
  }
  if (age.isNegative || age.inSeconds < 1) {
    return 'baru saja';
  }
  if (age.inSeconds < 60) {
    return '${age.inSeconds} dtk lalu';
  }
  if (age.inMinutes < 60) {
    return '${age.inMinutes} mnt lalu';
  }
  if (age.inHours < 24) {
    return '${age.inHours} jam lalu';
  }
  return '${age.inDays} hr lalu';
}

/// Durasi tanpa kata "lalu", dipakai pada kalimat penjelas hero.
String formatDurationId(Duration? age) {
  if (age == null) {
    return 'beberapa saat';
  }
  if (age.isNegative || age.inSeconds < 1) {
    return 'beberapa detik';
  }
  if (age.inSeconds < 60) {
    return '${age.inSeconds} detik';
  }
  if (age.inMinutes < 60) {
    return '${age.inMinutes} menit';
  }
  if (age.inHours < 24) {
    return '${age.inHours} jam';
  }
  return '${age.inDays} hari';
}

/// Tanggal lengkap singkat, misalnya `20 Nov 2026`.
String formatDateId(DateTime? dateTime) {
  if (dateTime == null) {
    return '-';
  }
  final local = dateTime.toLocal();
  return '${local.day} ${_bulan[local.month - 1]} ${local.year}';
}

/// Tanggal tanpa tahun, misalnya `20 Nov`.
String formatDateShortId(DateTime? dateTime) {
  if (dateTime == null) {
    return '-';
  }
  final local = dateTime.toLocal();
  return '${local.day} ${_bulan[local.month - 1]}';
}

/// Inisial satu huruf untuk avatar.
String formatInitial(String name) {
  final trimmed = name.trim();
  if (trimmed.isEmpty) {
    return '?';
  }
  return trimmed.substring(0, 1).toUpperCase();
}
