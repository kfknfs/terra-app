import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../domain/geo_actions.dart';
import '../domain/terra_ai_gateway.dart';
import '../domain/terra_ai_models.dart';
import '../domain/terra_ai_prompt.dart';
import '../domain/terra_local_advisor.dart';

/// Callback HTTP POST yang dapat diganti saat pengujian unit.
typedef GeminiPostCallback =
    Future<({int statusCode, String body})> Function(
      Uri uri,
      Map<String, String> headers,
      String body,
    );

/// Penyedia token Firebase Auth untuk proxy AI. Mengembalikan `null` bila
/// pengguna belum masuk.
typedef AiAuthTokenProvider = Future<String?> Function();

/// Gateway Gemini REST API (`generateContent`) tanpa ketergantungan paket baru.
///
/// Bila [proxyUrl] diisi (lewat `--dart-define=TERRA_AI_PROXY_URL=...`), semua
/// permintaan dikirim ke proxy bersama token Firebase Auth sehingga kunci
/// Gemini tidak perlu berada di dalam APK. Tanpa proxy, kunci langsung dipakai
/// bila ada (`--dart-define=GEMINI_API_KEY=...`).
///
/// Jika tidak ada keduanya, topik berada di luar pagar keselamatan TERRA, atau
/// panggilan jaringan gagal, gateway otomatis beralih dengan aman ke
/// [TerraLocalAdvisor].
class GeminiTerraAiGateway implements TerraAiGateway {
  GeminiTerraAiGateway({
    required String apiKey,
    this.model = 'gemini-3.5-flash-lite',
    this.timeout = const Duration(seconds: 15),
    this.postOverride,
    String proxyUrl = '',
    this.authTokenProvider,
  }) : _apiKey = apiKey.trim(),
       _proxyUrl = proxyUrl.trim();

  final String _apiKey;
  final String _proxyUrl;
  final String model;
  final Duration timeout;
  final GeminiPostCallback? postOverride;
  final AiAuthTokenProvider? authTokenProvider;

  @override
  bool get isCloudConfigured => _proxyUrl.isNotEmpty || _apiKey.isNotEmpty;

  @override
  Future<TerraAiReply> ask({
    required String question,
    required TerraSensorContext context,
    required List<AiChatMessage> recentMessages,
  }) async {
    final trimmed = question.trim();
    if (trimmed.isEmpty || !isCloudConfigured) {
      return _localReply(trimmed, context);
    }

    final uri = _proxyUrl.isNotEmpty
        ? Uri.parse(_proxyUrl)
        : Uri.https(
            'generativelanguage.googleapis.com',
            '/v1beta/models/$model:generateContent',
          );
    final payload = _buildPayload(
      question: trimmed,
      context: context,
      recentMessages: recentMessages,
    );

    try {
      final headers = <String, String>{
        'Content-Type': 'application/json; charset=utf-8',
      };
      if (_proxyUrl.isNotEmpty) {
        final token = await authTokenProvider?.call();
        if (token != null && token.isNotEmpty) {
          headers['Authorization'] = 'Bearer $token';
        }
      } else {
        headers['x-goog-api-key'] = _apiKey;
      }
      final response = await _postJson(
        uri,
        headers: headers,
        body: jsonEncode(payload),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final extracted = _extractReplyText(response.body);
        if (extracted != null && extracted.isNotEmpty) {
          final parsed = parseGeoActionTags(extracted);
          final actions = parsed.actions.isNotEmpty
              ? parsed.actions
              : TerraLocalAdvisor.inferGuideActions(trimmed);
          return TerraAiReply(
            text: parsed.text,
            source: AiReplySource.gemini,
            actions: actions,
          );
        }
      }

      debugPrint(
        'TERRA AI: Gemini merespons status ${response.statusCode}, memakai fallback lokal.',
      );
    } on Object catch (error) {
      debugPrint(
        'TERRA AI: gagal menghubungi Gemini ($error), memakai fallback lokal.',
      );
    }

    return _localReply(
      trimmed,
      context,
      fallbackNotice:
          'Koneksi ke layanan Gemini sedang tidak tersedia. Menampilkan analisis lokal dari data sensor terakhir.',
    );
  }

  TerraAiReply _localReply(
    String question,
    TerraSensorContext context, {
    String? fallbackNotice,
  }) {
    final rich = TerraLocalAdvisor.respondRich(
      question: question,
      context: context,
    );
    return TerraAiReply(
      text: rich.text,
      source: AiReplySource.localFallback,
      fallbackNotice: fallbackNotice,
      actions: rich.actions,
    );
  }

  Map<String, Object?> _buildPayload({
    required String question,
    required TerraSensorContext context,
    required List<AiChatMessage> recentMessages,
  }) {
    final historyWindow = recentMessages.length <= 10
        ? recentMessages
        : recentMessages.sublist(recentMessages.length - 10);

    final userPrompt = StringBuffer();
    final userContext = context.toUserContext();
    if (userContext.isNotEmpty) {
      userPrompt
        ..writeln('[PENGGUNA AKTIF]')
        ..writeln(userContext)
        ..writeln();
    }
    if (context.includeSensorContext) {
      userPrompt
        ..writeln(
          '[REFERENSI SENSOR TERRA - gunakan HANYA jika relevan dengan '
          'pertanyaan atau saat status live WASPADA/BAHAYA]',
        )
        ..writeln(context.toPromptContext())
        ..writeln();
    }
    userPrompt
      ..writeln('[PERTANYAAN PENGGUNA]')
      ..write(question);

    final contents = <Map<String, Object?>>[
      for (final msg in historyWindow)
        if (msg.text.trim().isNotEmpty)
          <String, Object?>{
            'role': msg.isUser ? 'user' : 'model',
            'parts': <Map<String, String>>[
              <String, String>{'text': msg.text.trim()},
            ],
          },
      <String, Object?>{
        'role': 'user',
        'parts': <Map<String, String>>[
          <String, String>{'text': userPrompt.toString()},
        ],
      },
    ];

    return <String, Object?>{
      'system_instruction': <String, Object?>{
        'parts': <Map<String, String>>[
          <String, String>{'text': terraAiSystemPrompt.trim()},
        ],
      },
      'contents': contents,
      'generationConfig': <String, Object?>{
        'temperature': 0.35,
        'maxOutputTokens': 950,
      },
    };
  }

  Future<({int statusCode, String body})> _postJson(
    Uri uri, {
    required Map<String, String> headers,
    required String body,
  }) async {
    final override = postOverride;
    if (override != null) {
      return override(uri, headers, body).timeout(timeout);
    }

    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final request = await client.postUrl(uri).timeout(timeout);
      headers.forEach(request.headers.set);
      request.add(utf8.encode(body));
      final response = await request.close().timeout(timeout);
      final responseBody = await utf8.decoder
          .bind(response)
          .join()
          .timeout(timeout);
      return (statusCode: response.statusCode, body: responseBody);
    } finally {
      client.close(force: true);
    }
  }

  String? _extractReplyText(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map) {
      return null;
    }
    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      return null;
    }
    final first = candidates.first;
    if (first is! Map) {
      return null;
    }
    final content = first['content'];
    if (content is! Map) {
      return null;
    }
    final parts = content['parts'];
    if (parts is! List || parts.isEmpty) {
      return null;
    }
    final texts = <String>[];
    for (final part in parts) {
      if (part is Map && part['text'] is String) {
        final chunk = (part['text'] as String).trim();
        if (chunk.isNotEmpty) {
          texts.add(chunk);
        }
      }
    }
    if (texts.isEmpty) {
      return null;
    }
    return texts.join('\n').replaceAll('\u2014', '-');
  }
}
