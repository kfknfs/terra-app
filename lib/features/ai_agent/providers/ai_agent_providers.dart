import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/providers/auth_providers.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../../history/providers/history_providers.dart';
import '../data/gemini_terra_ai_gateway.dart';
import '../domain/ai_draft_storage.dart';
import '../domain/geo_motion_spec.dart';
import '../domain/geo_weather.dart';
import '../domain/terra_ai_gateway.dart';
import '../domain/terra_ai_models.dart';
import '../domain/terra_local_advisor.dart';
import 'geo_companion_providers.dart';

/// Penyimpanan draf pesan Asisten AI. `main()` menggantinya dengan
/// [SharedPreferencesAiDraftStorage].
final aiDraftStorageProvider = Provider<AiDraftStorage>((ref) {
  return InMemoryAiDraftStorage();
});

/// Token Firebase Auth pengguna aktif untuk proxy AI. `null` bila belum masuk.
Future<String?> _firebaseIdToken() async {
  try {
    return await FirebaseAuth.instance.currentUser?.getIdToken();
  } on Object catch (error) {
    debugPrint('TERRA AI: gagal mengambil token Firebase: $error');
    return null;
  }
}

/// Gateway AI aktif. Dapat di-override saat pengujian widget/unit.
final terraAiGatewayProvider = Provider<TerraAiGateway>((ref) {
  return GeminiTerraAiGateway(
    apiKey: AppConfig.geminiApiKey,
    model: AppConfig.geminiModel,
    proxyUrl: AppConfig.aiProxyUrl,
    authTokenProvider: AppConfig.hasAiProxyUrl ? _firebaseIdToken : null,
  );
});

/// Gateway prakiraan hujan. Default tidak menyentuh jaringan; `main()` menggantinya
/// dengan [OpenMeteoWeatherGateway] pada build non-mock.
final terraWeatherGatewayProvider = Provider<TerraWeatherGateway>((ref) {
  return const NoopTerraWeatherGateway();
});

/// State percakapan pada tab Asisten TERRA.
@immutable
class AiAgentState {
  const AiAgentState({
    required this.messages,
    this.isLoading = false,
    this.errorBanner,
    this.includeLiveContext = true,
    this.lastQuestion,
  });

  final List<AiChatMessage> messages;
  final bool isLoading;
  final String? errorBanner;
  final bool includeLiveContext;
  final String? lastQuestion;

  AiAgentState copyWith({
    List<AiChatMessage>? messages,
    bool? isLoading,
    String? errorBanner,
    bool clearErrorBanner = false,
    bool? includeLiveContext,
    String? lastQuestion,
  }) {
    return AiAgentState(
      messages: messages ?? this.messages,
      isLoading: isLoading ?? this.isLoading,
      errorBanner: clearErrorBanner
          ? null
          : (errorBanner ?? this.errorBanner),
      includeLiveContext: includeLiveContext ?? this.includeLiveContext,
      lastQuestion: lastQuestion ?? this.lastQuestion,
    );
  }
}

final aiAgentControllerProvider =
    NotifierProvider<AiAgentController, AiAgentState>(AiAgentController.new);

class AiAgentController extends Notifier<AiAgentState> {
  bool _disposed = false;
  int _seq = 0;
  AppUser? _lastUser;

  @override
  AiAgentState build() {
    _disposed = false;
    ref.onDispose(() => _disposed = true);
    return AiAgentState(messages: [_buildWelcomeMessage()]);
  }

  AiChatMessage _buildWelcomeMessage() {
    final now = ref.read(clockProvider)();
    return AiChatMessage(
      id: 'welcome',
      role: AiMessageRole.assistant,
      text:
          'Halo, saya Geo, Asisten TERRA. Tanyakan kondisi sensor Node-01 saat '
          'ini, ringkasan riwayat 24 jam, arti ambang kemiringan, atau langkah '
          'mitigasi dan evakuasi longsor.',
      timestamp: now,
    );
  }

  String _nextId(String prefix) {
    _seq++;
    return '$prefix-$_seq';
  }

  void toggleIncludeLiveContext() {
    state = state.copyWith(includeLiveContext: !state.includeLiveContext);
  }

  void dismissErrorBanner() {
    if (state.errorBanner != null) {
      state = state.copyWith(clearErrorBanner: true);
    }
  }

  void clearConversation() {
    if (_disposed) {
      return;
    }
    state = AiAgentState(
      messages: [_buildWelcomeMessage()],
      includeLiveContext: state.includeLiveContext,
    );
  }

  Future<void> retryLast() async {
    final question = state.lastQuestion;
    if (question == null || question.trim().isEmpty || state.isLoading) {
      return;
    }
    await _dispatchQuestion(
      question,
      appendUserBubble: false,
      user: _lastUser,
    );
  }

  Future<void> sendMessage(String rawText, {AppUser? user}) async {
    final question = rawText.trim();
    if (question.isEmpty || state.isLoading) {
      return;
    }
    if (user != null) {
      _lastUser = user;
    }
    await _dispatchQuestion(
      question,
      appendUserBubble: true,
      user: user ?? _lastUser,
    );
  }

  Future<void> _dispatchQuestion(
    String question, {
    required bool appendUserBubble,
    AppUser? user,
  }) async {
    final gateway = ref.read(terraAiGatewayProvider);
    final clock = ref.read(clockProvider);
    final now = clock();

    final resolvedUser = user ?? ref.read(authStateProvider).asData?.value;
    final activeUserName = resolvedUser?.namaTampilan;
    final activeUserEmail = resolvedUser?.email;

    final dashboardState = ref.read(dashboardViewModelProvider);
    final historyList =
        ref.read(historyEntriesProvider).asData?.value ?? const [];

    var sensorContext = state.includeLiveContext
        ? TerraSensorContext(
            condition: dashboardState.condition,
            telemetry: dashboardState.telemetry,
            dataAge: dashboardState.dataAge,
            serverNow: dashboardState.serverNow,
            history: historyList,
            trend: dashboardState.trend,
            activeUserName: activeUserName,
            activeUserEmail: activeUserEmail,
          )
        : TerraSensorContext.empty(
            serverNow: dashboardState.serverNow,
            activeUserName: activeUserName,
            activeUserEmail: activeUserEmail,
          );

    final priorMessages = state.messages;
    final nextMessages = appendUserBubble
        ? <AiChatMessage>[
            ...priorMessages,
            AiChatMessage(
              id: _nextId('user'),
              role: AiMessageRole.user,
              text: question,
              timestamp: now,
              usedLiveContext: state.includeLiveContext,
            ),
          ]
        : priorMessages;

    state = state.copyWith(
      messages: List<AiChatMessage>.unmodifiable(nextMessages),
      isLoading: true,
      clearErrorBanner: true,
      lastQuestion: question,
    );

    final companion = ref.read(geoCompanionControllerProvider.notifier);
    companion.setMood(GeoCompanionMood.thinking);

    if (TerraLocalAdvisor.needsWeatherForecast(question)) {
      companion.whisper('Cek cuaca GPS...');
      TerraWeatherForecast? forecast;
      try {
        forecast = await ref.read(terraWeatherGatewayProvider).fetchForecast();
      } on Object catch (error) {
        debugPrint('TERRA AI: prakiraan cuaca gagal: $error');
      }
      if (_disposed) {
        return;
      }
      companion.clearWhisper();
      if (forecast != null) {
        sensorContext = sensorContext.copyWith(weather: forecast);
      }
    }

    final reply = await gateway.ask(
      question: question,
      context: sensorContext,
      recentMessages: priorMessages.where((m) => m.id != 'welcome').toList(),
    );

    if (_disposed) {
      return;
    }
    companion.setMood(GeoCompanionMood.idle);

    final replyTime = clock();
    final updatedMessages = <AiChatMessage>[
      ...state.messages,
      AiChatMessage(
        id: _nextId('assistant'),
        role: AiMessageRole.assistant,
        text: reply.text,
        timestamp: replyTime,
        source: reply.source,
        usedLiveContext: state.includeLiveContext,
        actions: reply.actions,
      ),
    ];

    state = state.copyWith(
      messages: List<AiChatMessage>.unmodifiable(updatedMessages),
      isLoading: false,
      errorBanner: reply.fallbackNotice,
      clearErrorBanner: reply.fallbackNotice == null,
    );
  }
}
