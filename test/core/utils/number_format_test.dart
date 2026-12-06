import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/utils/number_format.dart';

void main() {
  group('formatNumber', () {
    test('desimal koma dan ribuan titik', () {
      expect(formatNumber(1234.56), '1.234,6');
      expect(formatNumber(-2.3), '-2,3');
      expect(formatNumber(0), '0,0');
      expect(formatNumber(1234567.8), '1.234.567,8');
    });

    test('null dan nilai tak hingga menjadi tanda hubung', () {
      expect(formatNumber(null), '-');
      expect(formatNumber(double.nan), '-');
      expect(formatNumber(double.infinity), '-');
    });

    test('satuan menempel setelah angka', () {
      expect(formatAngle(12.6), '12,6°');
      expect(formatPercent(45.2), '45,2%');
      expect(formatGram(0.02), '0,02 g');
      expect(formatTemperature(28.4), '28,4°C');
      expect(formatTemperature(null), '-');
      expect(formatRelativeHumidity(71.0), '71% RH');
      expect(formatRelativeHumidity(71.4), '71,4% RH');
      expect(formatRelativeHumidity(null), '-');
    });
  });

  group('waktu dan tanggal', () {
    test('jam lokal dengan dan tanpa detik', () {
      final waktu = DateTime(2026, 11, 20, 14, 32, 7);

      expect(formatClock(waktu), '14:32:07');
      expect(formatClock(waktu, withSeconds: false), '14:32');
      expect(formatClock(null), '-');
    });

    test('usia data dalam bahasa manusia', () {
      expect(formatRelative(null), '-');
      expect(formatRelative(Duration.zero), 'baru saja');
      expect(formatRelative(const Duration(seconds: 5)), '5 dtk lalu');
      expect(formatRelative(const Duration(minutes: 3)), '3 mnt lalu');
      expect(formatRelative(const Duration(hours: 2)), '2 jam lalu');
      expect(formatRelative(const Duration(days: 2)), '2 hr lalu');
    });

    test('durasi untuk kalimat hero', () {
      expect(formatDurationId(null), 'beberapa saat');
      expect(formatDurationId(Duration.zero), 'beberapa detik');
      expect(formatDurationId(const Duration(seconds: 9)), '9 detik');
      expect(formatDurationId(const Duration(minutes: 3)), '3 menit');
    });

    test('tanggal Indonesia', () {
      final waktu = DateTime(2026, 11, 20);

      expect(formatDateId(waktu), '20 Nov 2026');
      expect(formatDateShortId(waktu), '20 Nov');
      expect(formatDateId(null), '-');
    });

    test('latensi milidetik dan detik', () {
      expect(formatLatency(null), '-');
      expect(formatLatency(const Duration(milliseconds: 842)), '842 ms');
      expect(formatLatency(const Duration(milliseconds: 1500)), '1,5 dtk');
      expect(formatLatency(const Duration(seconds: -1)), '-');
    });
  });

  test('inisial avatar selalu satu huruf besar', () {
    expect(formatInitial('kafka nafisa'), 'K');
    expect(formatInitial('  Anisa  '), 'A');
    expect(formatInitial(''), '?');
  });
}
