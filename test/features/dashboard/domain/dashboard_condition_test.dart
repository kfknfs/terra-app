import 'package:flutter_test/flutter_test.dart';
import 'package:terra/features/dashboard/domain/dashboard_condition.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';

void main() {
  group('resolveDashboardCondition', () {
    test('koneksi terputus selalu menang atas kondisi lain', () {
      final condition = resolveDashboardCondition(
        connected: false,
        hasReading: true,
        age: const Duration(days: 1),
        status: TerraStatus.bahaya,
      );

      expect(condition, DashboardCondition.koneksiTerputus);
    });

    test('belum ada pembacaan berarti menunggu data', () {
      final condition = resolveDashboardCondition(
        connected: true,
        hasReading: false,
        age: null,
        status: null,
      );

      expect(condition, DashboardCondition.menungguData);
    });

    test('status hilang walau ada timestamp tetap menunggu data', () {
      final condition = resolveDashboardCondition(
        connected: true,
        hasReading: true,
        age: Duration.zero,
        status: null,
      );

      expect(condition, DashboardCondition.menungguData);
    });

    test('data lebih tua dari 10 detik menjadi data usang', () {
      final condition = resolveDashboardCondition(
        connected: true,
        hasReading: true,
        age: const Duration(seconds: 11),
        status: TerraStatus.aman,
      );

      expect(condition, DashboardCondition.dataUsang);
    });

    test('tepat 10 detik masih dianggap live', () {
      final condition = resolveDashboardCondition(
        connected: true,
        hasReading: true,
        age: const Duration(seconds: 10),
        status: TerraStatus.aman,
      );

      expect(condition, DashboardCondition.aman);
    });

    test('tiga status firmware dipetakan ke kondisi live', () {
      for (final status in TerraStatus.values) {
        final condition = resolveDashboardCondition(
          connected: true,
          hasReading: true,
          age: const Duration(seconds: 2),
          status: status,
        );

        expect(condition.status, status);
        expect(condition.isLive, isTrue);
      }
    });
  });

  group('isReadingStale', () {
    test('null dan lebih dari 10 detik dianggap usang', () {
      expect(isReadingStale(null), isTrue);
      expect(isReadingStale(const Duration(seconds: 10)), isFalse);
      expect(isReadingStale(const Duration(seconds: 11)), isTrue);
    });
  });

  group('DashboardCondition', () {
    test('label pill dan judul hero sesuai desain', () {
      expect(DashboardCondition.aman.pillLabel, 'Live');
      expect(DashboardCondition.dataUsang.pillLabel, 'Usang');
      expect(DashboardCondition.koneksiTerputus.pillLabel, 'Offline');
      expect(DashboardCondition.menungguData.pillLabel, 'Menunggu');
      expect(DashboardCondition.dataUsang.heroTitle, 'DATA USANG');
      expect(DashboardCondition.koneksiTerputus.heroTitle, 'KONEKSI TERPUTUS');
    });
  });
}
