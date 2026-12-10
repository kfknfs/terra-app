import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:terra/features/ai_agent/data/gemini_terra_ai_gateway.dart';
import 'package:terra/features/ai_agent/data/open_meteo_weather_gateway.dart';
import 'package:terra/features/ai_agent/domain/geo_actions.dart';
import 'package:terra/features/ai_agent/domain/geo_weather.dart';
import 'package:terra/features/ai_agent/domain/terra_ai_models.dart';
import 'package:terra/features/ai_agent/domain/terra_local_advisor.dart';
import 'package:terra/features/dashboard/domain/dashboard_condition.dart';
import 'package:terra/features/dashboard/domain/dashboard_view_state.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';

import '../../support/dashboard_fixtures.dart';

class _FakeLocation implements DeviceLocationGateway {
  _FakeLocation(this.result);

  final DeviceLocationResult result;
  int calls = 0;

  @override
  Future<DeviceLocationResult> currentCoordinates() async {
    calls++;
    return result;
  }
}

Map<String, Object?> _openMeteoJson(DateTime now, {List<int>? chances, List<double>? mm}) {
  final times = <String>[];
  final probs = <int>[];
  final rain = <double>[];
  for (var i = 0; i < 30; i++) {
    final t = DateTime(now.year, now.month, now.day, now.hour).add(Duration(hours: i));
    times.add(t.toIso8601String().substring(0, 16));
    probs.add(chances != null && i < chances.length ? chances[i] : 10);
    rain.add(mm != null && i < mm.length ? mm[i] : 0.0);
  }
  return {
    'current': {'temperature_2m': 27.5},
    'hourly': {
      'time': times,
      'precipitation_probability': probs,
      'precipitation': rain,
    },
  };
}

List<TrendPoint> _rising() {
  final base = dashboardTestNow;
  return [
    TrendPoint(timestamp: base.subtract(const Duration(minutes: 4)), tilt: 1.0, moisture: 40),
    TrendPoint(timestamp: base.subtract(const Duration(minutes: 2)), tilt: 1.8, moisture: 44),
    TrendPoint(timestamp: base, tilt: 2.4, moisture: 48),
  ];
}

TerraSensorContext _liveContext({
  TerraStatus status = TerraStatus.aman,
  List<TrendPoint> trend = const [],
  TerraWeatherForecast? weather,
}) {
  return TerraSensorContext(
    condition: switch (status) {
      TerraStatus.aman => DashboardCondition.aman,
      TerraStatus.waspada => DashboardCondition.waspada,
      TerraStatus.bahaya => DashboardCondition.bahaya,
    },
    telemetry: telemetryFor(status),
    dataAge: Duration.zero,
    serverNow: dashboardTestNow,
    trend: trend,
    weather: weather,
  );
}

void main() {
  final now = DateTime(2026, 11, 20, 14, 32);

  group('TerraWeatherForecast', () {
    test('membaca JSON Open-Meteo menjadi ringkasan 6 dan 24 jam', () {
      final forecast = TerraWeatherForecast.parseOpenMeteoJson(
        _openMeteoJson(
          now,
          chances: [20, 30, 80, 60, 10, 10, 10, 90],
          mm: [0, 0, 3.0, 2.5, 0, 0, 0, 5.0],
        ),
        coordinates: GeoCoordinates.semarangDefault,
        now: now,
      );
      expect(forecast, isNotNull);
      expect(forecast!.maxRainChance6h, 80);
      expect(forecast.maxRainChance24h, 90);
      expect(forecast.rainMm6h, closeTo(5.5, 0.001));
      expect(forecast.rainMm24h, closeTo(10.5, 0.001));
      expect(forecast.currentTempC, 27.5);
      expect(forecast.hasRainRisk, isTrue);
      expect(forecast.summaryLine, contains('80%'));
    });

    test('bentuk data yang salah menghasilkan null', () {
      expect(
        TerraWeatherForecast.parseOpenMeteoJson(
          {'hourly': 'rusak'},
          coordinates: GeoCoordinates.semarangDefault,
          now: now,
        ),
        isNull,
      );
      expect(
        TerraWeatherForecast.parseOpenMeteoJson(
          {
            'hourly': {
              'time': <String>[],
              'precipitation_probability': <int>[],
              'precipitation': <double>[],
            },
          },
          coordinates: GeoCoordinates.semarangDefault,
          now: now,
        ),
        isNull,
      );
    });

    test('hari cerah tidak berisiko dan berlabel minim', () {
      final forecast = TerraWeatherForecast.parseOpenMeteoJson(
        _openMeteoJson(now),
        coordinates: GeoCoordinates.semarangDefault,
        now: now,
      )!;
      expect(forecast.hasRainRisk, isFalse);
      expect(forecast.rainIntensityLabel, 'minim');
    });
  });

  group('OpenMeteoWeatherGateway', () {
    test('GPS ditolak memakai koordinat Semarang dan mengisi cache 30 menit', () async {
      var clock = now;
      var calls = 0;
      Uri? lastUri;
      final gateway = OpenMeteoWeatherGateway(
        locationGateway: _FakeLocation(const DeviceLocationResult.denied()),
        clock: () => clock,
        getOverride: (uri) async {
          calls++;
          lastUri = uri;
          return jsonEncode(_openMeteoJson(now, chances: [70, 70]));
        },
      );

      final first = await gateway.fetchForecast();
      expect(first, isNotNull);
      expect(first!.coordinates.isDeviceGps, isFalse);
      expect(lastUri!.host, 'api.open-meteo.com');
      expect(lastUri!.queryParameters['latitude'], '-7.052');
      expect(lastUri!.queryParameters['longitude'], '110.436');

      await gateway.fetchForecast();
      expect(calls, 1);

      clock = now.add(const Duration(minutes: 31));
      await gateway.fetchForecast();
      expect(calls, 2);
    });

    test('GPS perangkat dipakai bila tersedia', () async {
      Uri? lastUri;
      final gateway = OpenMeteoWeatherGateway(
        locationGateway: _FakeLocation(
          const DeviceLocationResult.ok(
            GeoCoordinates(
              latitude: -6.2,
              longitude: 106.8,
              isDeviceGps: true,
              label: 'Lokasi HP',
            ),
          ),
        ),
        clock: () => now,
        getOverride: (uri) async {
          lastUri = uri;
          return jsonEncode(_openMeteoJson(now));
        },
      );
      final forecast = await gateway.fetchForecast();
      expect(forecast!.coordinates.isDeviceGps, isTrue);
      expect(lastUri!.queryParameters['latitude'], '-6.200');
    });

    test('jaringan gagal mengembalikan null tanpa melempar', () async {
      final gateway = OpenMeteoWeatherGateway(
        locationGateway: _FakeLocation(const DeviceLocationResult.unavailable()),
        clock: () => now,
        getOverride: (_) async => throw Exception('offline'),
      );
      expect(await gateway.fetchForecast(), isNull);
    });
  });

  group('TerraTrendAnalysis', () {
    test('tren naik terbaca beserta sisa ke ambang', () {
      final analysis = TerraTrendAnalysis.fromPoints(_rising());
      expect(analysis.isAvailable, isTrue);
      expect(analysis.tiltDirection, TrendDirection.naik);
      expect(analysis.moistureDirection, TrendDirection.naik);
      expect(analysis.marginToWaspada, closeTo(0.6, 0.001));
      expect(analysis.marginToBahaya, closeTo(11.6, 0.001));
    });

    test('titik terlalu sedikit dianggap belum tersedia', () {
      expect(TerraTrendAnalysis.fromPoints(_rising().take(2).toList()).isAvailable,
          isFalse);
    });

    test('perubahan kecil dianggap stabil', () {
      final points = [
        TrendPoint(timestamp: now.subtract(const Duration(minutes: 3)), tilt: 2.0, moisture: 50),
        TrendPoint(timestamp: now.subtract(const Duration(minutes: 1)), tilt: 2.1, moisture: 50.5),
        TrendPoint(timestamp: now, tilt: 2.2, moisture: 50.8),
      ];
      final analysis = TerraTrendAnalysis.fromPoints(points);
      expect(analysis.tiltDirection, TrendDirection.stabil);
      expect(analysis.moistureDirection, TrendDirection.stabil);
    });
  });

  group('TerraLocalAdvisor.respondRich', () {
    test('perkiraan hari ini menggabungkan tren, hujan, dan prospek risiko', () {
      final forecast = TerraWeatherForecast.parseOpenMeteoJson(
        _openMeteoJson(now, chances: [90, 90, 90], mm: [6, 6, 6]),
        coordinates: GeoCoordinates.semarangDefault,
        now: now,
      )!;
      final reply = TerraLocalAdvisor.respondRich(
        question: 'Perkiraan kondisi lereng hari ini',
        context: _liveContext(trend: _rising(), weather: forecast),
      );
      expect(reply.text, contains('Perkiraan kondisi lereng hari ini'));
      expect(reply.text, contains('Prospek risiko'));
      expect(reply.text, contains('Tinggi'));
      expect(reply.text, contains('bukan prediksi pasti'));
      expect(reply.text.contains('\u2014'), isFalse);
      expect(reply.actions, isNotEmpty);
      expect(
        reply.actions.map((a) => a.target),
        contains(GeoTargetId.dashboardTrendChart),
      );
    });

    test('tanpa prakiraan hujan tetap menjawab dan menyebut data belum ada', () {
      final reply = TerraLocalAdvisor.respondRich(
        question: 'Prediksi kondisi lereng besok',
        context: _liveContext(),
      );
      expect(reply.text, contains('Prakiraan hujan belum tersedia'));
      expect(reply.text, contains('Prospek risiko'));
    });

    test('data tidak live tidak dinilai aman', () {
      final reply = TerraLocalAdvisor.respondRich(
        question: 'Perkiraan hari ini',
        context: TerraSensorContext.empty(serverNow: now),
      );
      expect(reply.text, contains('belum bisa dinilai'));
      expect(reply.text, contains('tidak boleh dianggap aman'));
    });

    test('permintaan tur memberi tombol mulai tur', () {
      final reply = TerraLocalAdvisor.respondRich(
        question: 'Tur fitur TERRA',
        context: _liveContext(),
      );
      expect(reply.actions.single, GeoAction.tourStart);
      expect(reply.actions.single.isTour, isTrue);
    });

    test('pertanyaan letak fitur menunjuk target yang tepat', () {
      final overlay = TerraLocalAdvisor.respondRich(
        question: 'Di mana tombol tes overlay?',
        context: _liveContext(),
      );
      expect(overlay.actions.single.target, GeoTargetId.aboutBackgroundMonitor);

      final csv = TerraLocalAdvisor.respondRich(
        question: 'Cara ekspor CSV riwayat',
        context: _liveContext(),
      );
      expect(csv.actions.single.target, GeoTargetId.historyExportCsv);

      final klino = TerraLocalAdvisor.respondRich(
        question: 'Tunjukkan klinometer',
        context: _liveContext(),
      );
      expect(klino.actions.single.target, GeoTargetId.dashboardClinometer);
    });

    test('pertanyaan lama tidak dibajak fitur panduan', () {
      for (final question in const [
        'Analisis kondisi saat ini',
        'Jelaskan ambang sensor',
        'Langkah mitigasi sekarang',
        'Ringkas riwayat 24 jam',
      ]) {
        final reply = TerraLocalAdvisor.respondRich(
          question: question,
          context: _liveContext(),
        );
        expect(reply.actions, isEmpty, reason: question);
        expect(
          reply.text,
          TerraLocalAdvisor.respond(question: question, context: _liveContext()),
          reason: question,
        );
      }
    });

    test('needsWeatherForecast hanya benar untuk pertanyaan perkiraan', () {
      expect(TerraLocalAdvisor.needsWeatherForecast('Perkiraan kondisi hari ini'), isTrue);
      expect(TerraLocalAdvisor.needsWeatherForecast('Apakah hujan besok berbahaya?'), isTrue);
      expect(TerraLocalAdvisor.needsWeatherForecast('Analisis kondisi saat ini'), isFalse);
      expect(TerraLocalAdvisor.needsWeatherForecast('Buatkan resep nasi goreng'), isFalse);
    });
  });

  group('GeminiTerraAiGateway lewat proxy', () {
    test('mengirim token Bearer ke proxy dan membaca tag aksi', () async {
      Uri? seenUri;
      Map<String, String>? seenHeaders;
      final gateway = GeminiTerraAiGateway(
        apiKey: '',
        proxyUrl: 'https://proxy.example.com/ai',
        authTokenProvider: () async => 'tok123',
        postOverride: (uri, headers, body) async {
          seenUri = uri;
          seenHeaders = headers;
          return (
            statusCode: 200,
            body: jsonEncode({
              'candidates': [
                {
                  'content': {
                    'parts': [
                      {'text': 'Filter ada di atas daftar.\n[ACTION:history_filter]'},
                    ],
                  },
                },
              ],
            }),
          );
        },
      );

      expect(gateway.isCloudConfigured, isTrue);
      final reply = await gateway.ask(
        question: 'Di mana filter riwayat?',
        context: _liveContext(),
        recentMessages: const [],
      );
      expect(seenUri!.host, 'proxy.example.com');
      expect(seenHeaders!['Authorization'], 'Bearer tok123');
      expect(seenHeaders!.containsKey('x-goog-api-key'), isFalse);
      expect(reply.source, AiReplySource.gemini);
      expect(reply.text, 'Filter ada di atas daftar.');
      expect(reply.actions.single.target, GeoTargetId.historyFilter);
    });

    test('kunci langsung tetap memakai header x-goog-api-key', () async {
      Map<String, String>? seenHeaders;
      final gateway = GeminiTerraAiGateway(
        apiKey: 'kunci-uji',
        postOverride: (uri, headers, body) async {
          seenHeaders = headers;
          return (statusCode: 500, body: '{}');
        },
      );
      final reply = await gateway.ask(
        question: 'Analisis kondisi saat ini',
        context: _liveContext(),
        recentMessages: const [],
      );
      expect(seenHeaders!['x-goog-api-key'], 'kunci-uji');
      expect(reply.source, AiReplySource.localFallback);
      expect(reply.fallbackNotice, isNotNull);
    });

    test('tanpa proxy dan kunci memakai penasihat lokal', () async {
      final gateway = GeminiTerraAiGateway(apiKey: '');
      expect(gateway.isCloudConfigured, isFalse);
      final reply = await gateway.ask(
        question: 'Tur fitur TERRA',
        context: _liveContext(),
        recentMessages: const [],
      );
      expect(reply.source, AiReplySource.localFallback);
      expect(reply.actions.single.isTour, isTrue);
    });
  });
}
