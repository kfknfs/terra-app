import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/config/app_config.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/features/ai_agent/data/gemini_terra_ai_gateway.dart';
import 'package:terra/features/ai_agent/domain/terra_ai_gateway.dart';
import 'package:terra/features/ai_agent/domain/terra_ai_models.dart';
import 'package:terra/features/ai_agent/domain/terra_ai_prompt.dart';
import 'package:terra/features/ai_agent/domain/terra_local_advisor.dart';
import 'package:terra/features/ai_agent/presentation/ai_agent_screen.dart';
import 'package:terra/features/ai_agent/presentation/widgets/geo_mascot_avatar.dart';
import 'package:terra/features/ai_agent/providers/ai_agent_providers.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';
import 'package:terra/features/dashboard/domain/dashboard_condition.dart';
import 'package:terra/features/dashboard/domain/terra_status.dart';
import 'package:terra/features/dashboard/providers/dashboard_providers.dart';
import 'package:terra/features/history/domain/history_entry.dart';
import 'package:terra/features/history/providers/history_providers.dart';

import '../../support/dashboard_fixtures.dart';
import '../../support/fake_dashboard_repository.dart';
import '../../support/fake_history_repository.dart';

class _ScriptedAiGateway implements TerraAiGateway {
  _ScriptedAiGateway({required this.handler});

  final Future<TerraAiReply> Function(
    String question,
    TerraSensorContext context,
  )
  handler;

  @override
  bool get isCloudConfigured => true;

  final List<TerraSensorContext> capturedContexts = [];

  @override
  Future<TerraAiReply> ask({
    required String question,
    required TerraSensorContext context,
    required List<AiChatMessage> recentMessages,
  }) {
    capturedContexts.add(context);
    return handler(question, context);
  }
}

void main() {
  test('AppConfig memiliki nilai default model Gemini aman tanpa secret keras', () {
    expect(AppConfig.geminiModel, isNotEmpty);
    expect(AppConfig.hasGeminiApiKey, isA<bool>());
  });

  test('guardrail topik menerima pertanyaan TERRA/longsor dan menolak topik di luar konteks', () {
    expect(isTopicRelevantToTerra('Bagaimana kondisi lereng saat ini?'), isTrue);
    expect(isTopicRelevantToTerra('Halo Geo, bagaimana kondisi lereng?'), isTrue);
    expect(isTopicRelevantToTerra('Ringkas riwayat 24 jam'), isTrue);
    expect(isTopicRelevantToTerra('Langkah mitigasi evakuasi longsor'), isTrue);
    expect(isTopicRelevantToTerra('Halo'), isTrue);
    expect(isTopicRelevantToTerra('aku siapa'), isTrue);
    expect(isTopicRelevantToTerra('siapa yang buat aplikasi ini?'), isTrue);
    expect(isTopicRelevantToTerra('siapa itu jizdan?'), isTrue);

    expect(isTopicRelevantToTerra('Buatkan resep nasi goreng'), isFalse);
    expect(isTopicRelevantToTerra('Siapa juara liga inggris malam ini?'), isFalse);
  });

  test('TerraLocalAdvisor menghormati status BAHAYA, Data Usang, Riwayat 24 jam, dan menolak off-topic', () {
    final now = dashboardTestNow;
    final history = [
      HistoryEntry(
        id: 'h2',
        statusLama: TerraStatus.waspada,
        statusBaru: TerraStatus.bahaya,
        pemicu: 'TiltMed2s 18.4 deg | Soil BASAH (Batas 14 deg)',
        timestamp: now.subtract(const Duration(hours: 2)).millisecondsSinceEpoch,
      ),
      HistoryEntry(
        id: 'h1',
        statusLama: TerraStatus.aman,
        statusBaru: TerraStatus.waspada,
        pemicu: 'TiltMed2s 4.1 deg | Soil BASAH',
        timestamp: now.subtract(const Duration(hours: 30)).millisecondsSinceEpoch,
      ),
    ];

    final dangerContext = TerraSensorContext(
      condition: DashboardCondition.bahaya,
      telemetry: telemetryFor(TerraStatus.bahaya, at: now),
      dataAge: const Duration(seconds: 2),
      serverNow: now,
      history: history,
    );

    final analysis = TerraLocalAdvisor.respond(
      question: 'Analisis kondisi saat ini',
      context: dangerContext,
    );
    expect(analysis, contains('BAHAYA'));
    expect(analysis, contains('34,8°'));

    final historySummary = TerraLocalAdvisor.respond(
      question: 'Ringkas riwayat 24 jam',
      context: dangerContext,
    );
    expect(historySummary, contains('1 transisi'));
    expect(historySummary, contains('BAHAYA: 1x'));

    final staleContext = TerraSensorContext(
      condition: DashboardCondition.dataUsang,
      telemetry: telemetryFor(TerraStatus.aman, at: now),
      dataAge: const Duration(seconds: 42),
      serverNow: now,
    );
    final staleReply = TerraLocalAdvisor.respond(
      question: 'Apakah sekarang aman?',
      context: staleContext,
    );
    expect(staleReply, contains('DATA USANG'));
    expect(staleReply, contains('tidak boleh diperlakukan sebagai AMAN'));

    final rejected = TerraLocalAdvisor.respond(
      question: 'Ceritakan tentang resep ayam goreng',
      context: dangerContext,
    );
    expect(rejected, contains('hanya dapat membantu topik'));
  });

  test('GeminiTerraAiGateway mengirim x-goog-api-key header dan fallback aman saat error', () async {
    final now = dashboardTestNow;
    final context = TerraSensorContext(
      condition: DashboardCondition.waspada,
      telemetry: telemetryFor(TerraStatus.waspada, at: now),
      dataAge: const Duration(seconds: 1),
      serverNow: now,
    );

    Uri? capturedUri;
    Map<String, String>? capturedHeaders;
    Map<String, Object?>? capturedBody;

    final successGateway = GeminiTerraAiGateway(
      apiKey: 'test-key-123',
      postOverride: (uri, headers, body) async {
        capturedUri = uri;
        capturedHeaders = headers;
        capturedBody = jsonDecode(body) as Map<String, Object?>;
        return (
          statusCode: 200,
          body: jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Status WASPADA terpantau aktif di Node-01.'},
                  ],
                },
              },
            ],
          }),
        );
      },
    );

    final okReply = await successGateway.ask(
      question: 'Analisis kondisi lereng saat ini',
      context: context,
      recentMessages: const [],
    );
    expect(capturedUri.toString(), contains('gemini-3.5-flash-lite:generateContent'));
    expect(capturedUri.toString(), isNot(contains('test-key-123')));
    expect(capturedHeaders?['x-goog-api-key'], 'test-key-123');
    expect(capturedBody?['system_instruction'], isNotNull);
    expect(okReply.source, AiReplySource.gemini);
    expect(okReply.fallbackNotice, isNull);
    expect(okReply.text, contains('Status WASPADA terpantau aktif'));

    final failingGateway = GeminiTerraAiGateway(
      apiKey: 'test-key-123',
      postOverride: (_, _, _) async => (statusCode: 503, body: 'unavailable'),
    );
    final fallbackReply = await failingGateway.ask(
      question: 'Analisis kondisi lereng saat ini',
      context: context,
      recentMessages: const [],
    );
    expect(fallbackReply.source, AiReplySource.localFallback);
    expect(fallbackReply.fallbackNotice, isNotNull);
    expect(fallbackReply.text, contains('WASPADA'));

    final guideReply = TerraLocalAdvisor.respondRich(
      question: 'Arahin cara ngecek suara alarm dan tes pop-up darurat',
      context: context,
    );
    expect(guideReply.actions.length, greaterThanOrEqualTo(2));
  });

  test('GeminiTerraAiGateway meneruskan follow-up, profil akun aktif, dan pertanyaan tim tanpa blokir keyword lokal', () async {
    final now = dashboardTestNow;
    final contextWithUser = TerraSensorContext(
      condition: DashboardCondition.dataUsang,
      telemetry: telemetryFor(TerraStatus.aman, at: now),
      dataAge: const Duration(hours: 1),
      serverNow: now,
      activeUserName: 'JIZDAN YUFLIKH RACHMAT [IK]',
      activeUserEmail: 'jizdan.33425112@mhs.polines.ac.id',
    );

    final capturedPrompts = <String>[];
    final gateway = GeminiTerraAiGateway(
      apiKey: 'test-key-123',
      postOverride: (uri, headers, body) async {
        final decoded = jsonDecode(body) as Map<String, Object?>;
        final contents = decoded['contents'] as List<Object?>;
        final last = contents.last as Map<String, Object?>;
        final parts = last['parts'] as List<Object?>;
        capturedPrompts.add((parts.first as Map<String, Object?>)['text'] as String);
        return (
          statusCode: 200,
          body: jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Balasan Gemini untuk konteks penuh.'},
                  ],
                },
              },
            ],
          }),
        );
      },
    );

    final followUpReply = await gateway.ask(
      question: 'siapa saja terangkan',
      context: contextWithUser,
      recentMessages: [
        AiChatMessage(
          id: 'u1',
          role: AiMessageRole.user,
          text: 'siapa yang buat aplikasi ini?',
          timestamp: now,
        ),
        AiChatMessage(
          id: 'a1',
          role: AiMessageRole.assistant,
          text: 'TERRA dibuat oleh Kelompok Aphelion IK-2B Polines.',
          timestamp: now,
          source: AiReplySource.gemini,
        ),
      ],
    );
    expect(followUpReply.source, AiReplySource.gemini);
    expect(capturedPrompts.single, contains('[PENGGUNA AKTIF]'));
    expect(capturedPrompts.single, contains('JIZDAN YUFLIKH RACHMAT [IK]'));
    expect(capturedPrompts.single, contains('Ketua / Firmware'));
    expect(capturedPrompts.single, contains('siapa saja terangkan'));

    final whoAmIReply = TerraLocalAdvisor.respondRich(
      question: 'aku siapa',
      context: contextWithUser,
    );
    expect(whoAmIReply.text, contains('JIZDAN YUFLIKH RACHMAT [IK]'));
    expect(whoAmIReply.text, contains('Ketua / Firmware'));

    final jizdanReply = TerraLocalAdvisor.respondRich(
      question: 'siapa itu jizdan?',
      context: contextWithUser,
    );
    expect(jizdanReply.text, contains('Jizdan Yuflikh R.'));
    expect(jizdanReply.text, contains('Kelompok Aphelion'));
    expect(jizdanReply.actions, isNotEmpty);

    final teamReply = TerraLocalAdvisor.respondRich(
      question: 'siapa yang buat aplikasi ini?',
      context: contextWithUser,
    );
    expect(teamReply.text, contains('Kafka Nafisa'));
    expect(teamReply.text, contains('Liliek Triyono'));
  });

  test('GeoMascotAvatar memetakan 4 ekspresi aset sesuai kondisi dan fault', () {
    expect(GeoMascotAvatar.assetFor(DashboardCondition.aman), 'assets/images/geo_aman.png');
    expect(GeoMascotAvatar.assetFor(DashboardCondition.waspada), 'assets/images/geo_waspada.png');
    expect(GeoMascotAvatar.assetFor(DashboardCondition.bahaya), 'assets/images/geo_bahaya.png');
    expect(GeoMascotAvatar.assetFor(DashboardCondition.menungguData), 'assets/images/geo_idle.png');
    expect(GeoMascotAvatar.assetFor(DashboardCondition.dataUsang), 'assets/images/geo_idle.png');
    expect(GeoMascotAvatar.assetFor(DashboardCondition.koneksiTerputus), 'assets/images/geo_idle.png');
    expect(
      GeoMascotAvatar.assetFor(DashboardCondition.aman, isSensorFault: true),
      'assets/images/geo_waspada.png',
    );
  });

  test('GeoMascotAvatar.animatedAssetFor memetakan ke 4 aset WebP animasi', () {
    expect(GeoMascotAvatar.animatedAssetFor(DashboardCondition.aman), 'assets/animations/geo_aman.webp');
    expect(GeoMascotAvatar.animatedAssetFor(DashboardCondition.waspada), 'assets/animations/geo_waspada.webp');
    expect(GeoMascotAvatar.animatedAssetFor(DashboardCondition.bahaya), 'assets/animations/geo_bahaya.webp');
    expect(GeoMascotAvatar.animatedAssetFor(DashboardCondition.menungguData), 'assets/animations/geo_idle.webp');
    expect(GeoMascotAvatar.animatedAssetFor(DashboardCondition.dataUsang), 'assets/animations/geo_idle.webp');
    expect(GeoMascotAvatar.animatedAssetFor(DashboardCondition.koneksiTerputus), 'assets/animations/geo_idle.webp');
    expect(
      GeoMascotAvatar.animatedAssetFor(DashboardCondition.aman, isSensorFault: true),
      'assets/animations/geo_waspada.webp',
    );
  });

  testWidgets('GeoMascotAvatar merender override Animated WebP dengan bayangan tanpa overflow', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(
            body: Center(
              child: GeoMascotAvatar(
                condition: DashboardCondition.aman,
                size: 66,
                showFloatingShadow: true,
                assetOverride: 'assets/animations/geo_aman.webp',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(GeoMascotAvatar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AiAgentScreen merender di tema Gelap/Terang 360x640, kirim pesan, toggle konteks, dan fallback error', (tester) async {
    tester.view.physicalSize = const Size(720, 1280);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final now = dashboardTestNow;
    final dashRepo = FakeDashboardRepository(
      telemetry: telemetryFor(TerraStatus.waspada, at: now),
    );
    final histRepo = FakeHistoryRepository(initialEntries: const []);
    final completer = Completer<TerraAiReply>();
    final scriptedGateway = _ScriptedAiGateway(
      handler: (question, _) => completer.future,
    );

    addTearDown(() {
      dashRepo.dispose();
      histRepo.dispose();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(dashRepo),
          historyRepositoryProvider.overrideWithValue(histRepo),
          clockProvider.overrideWithValue(() => now),
          terraAiGatewayProvider.overrideWithValue(scriptedGateway),
        ],
        child: MaterialApp(
          theme: AppTheme.dark,
          home: const Scaffold(
            body: AiAgentScreen(user: MockAuthRepository.mockUser),
          ),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 30));

    expect(tester.takeException(), isNull);
    expect(find.byType(GeoMascotAvatar), findsAtLeastNWidgets(2));
    expect(find.textContaining('Geo'), findsAtLeastNWidgets(1));
    expect(find.textContaining('utamakan alarm utama TERRA'), findsOneWidget);
    expect(find.text('Gemini AI'), findsOneWidget);
    expect(find.text('Analisis kondisi saat ini'), findsOneWidget);

    await tester.tap(find.text('Analisis kondisi saat ini'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Menganalisis data sensor...'), findsOneWidget);
    expect(scriptedGateway.capturedContexts.single.hasLiveTelemetry, isTrue);

    completer.complete(
      const TerraAiReply(
        text: 'Lereng berstatus WASPADA dengan sudut 21,7°.',
        source: AiReplySource.localFallback,
        fallbackNotice: 'Fallback lokal diuji.',
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Menganalisis data sensor...'), findsNothing);
    expect(find.text('Lereng berstatus WASPADA dengan sudut 21,7°.'), findsOneWidget);
    expect(find.text('Fallback lokal diuji.'), findsOneWidget);

    await tester.tap(find.text('Sertakan data sensor & riwayat 24 jam'));
    await tester.pump();

    await tester.enterText(find.byType(TextField), 'Langkah mitigasi sekarang');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 300));

    expect(scriptedGateway.capturedContexts, hasLength(2));
    expect(scriptedGateway.capturedContexts.last.telemetry, isNull);
    expect(scriptedGateway.capturedContexts.last.includeSensorContext, isFalse);
    expect(
      scriptedGateway.capturedContexts.last.activeUserName,
      MockAuthRepository.mockUser.namaTampilan,
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          dashboardRepositoryProvider.overrideWithValue(dashRepo),
          historyRepositoryProvider.overrideWithValue(histRepo),
          clockProvider.overrideWithValue(() => now),
          terraAiGatewayProvider.overrideWithValue(const LocalOnlyTerraAiGateway()),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(
            body: AiAgentScreen(user: MockAuthRepository.mockUser),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
