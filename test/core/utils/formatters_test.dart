import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/utils/formatters.dart';
import 'package:terra/data/models/reading.dart';

void main() {
  test('formatSudut dan formatPersen memakai koma dan fallback "-"', () {
    expect(formatSudut(-2.34), '-2,3°');
    expect(formatSudut(12.6), '12,6°');
    expect(formatSudut(-0.0), '0,0°');
    expect(formatSudut(null), '-');
    expect(formatSudut(double.nan), '-');

    expect(formatPersen(45.2), '45,2%');
    expect(formatPersen(null), '-');
  });

  test('formatGetaran mendukung vibrationDelta dan fallback vibration biner', () {
    expect(formatGetaran(null), '-');
    expect(
      formatGetaran(const Reading(vibration: 0, vibrationDelta: 0.02)),
      '0,02 g',
    );
    expect(formatGetaran(const Reading(vibration: 0)), 'Tenang');
    expect(formatGetaran(const Reading(vibration: 1)), 'Terdeteksi');
    expect(formatGetaran(const Reading(vibration: 0.46)), '0,46 g');
    expect(formatGetaran(const Reading()), '-');
  });

  test('formatJamMenitDetik memformat waktu lokal atau "-" bila kosong', () {
    expect(formatJamMenitDetik(null), '-');
    expect(formatJamMenitDetik(0), '-');
    expect(formatJamMenitDetik(-100), '-');

    final waktu = DateTime(2026, 12, 4, 8, 5, 9);
    expect(formatJamMenitDetik(waktu.millisecondsSinceEpoch), '08:05:09');
  });

  test('inisialPengguna mengambil huruf pertama kapital dengan aman', () {
    expect(inisialPengguna('Kafka (mock)'), 'K');
    expect(inisialPengguna('  jizdan'), 'J');
    expect(inisialPengguna('   '), '?');
  });
}
