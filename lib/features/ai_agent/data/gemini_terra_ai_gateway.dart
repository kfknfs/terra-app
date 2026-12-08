import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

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

/// Gateway Gemini REST API (`generateContent`) tanpa ketergantungan paket baru.
///
/// Jika kunci tidak disuntikkan via `--dart-define=GEMINI_API_KEY=...`,
/// topik berada di luar pagar keselamatan TERRA, atau panggilan jaringan gagal,
/// gateway otomatis beralih dengan aman ke [TerraLocalAdvisor].
class GeminiTerraAiGateway implements TerraAiGateway {
  GeminiTerraAiGateway({
    required String apiKey,
    this.model = 'gemini-2.5-flash',
    this.timeout = const Duration(seconds: 15),
    this.postOverride,
  }) : _apiKey = apiKey.trim();

  final String _apiKey;
  final String model;
  final Duration timeout;
  final GeminiPostCallback? postOverride;

  @override
  bool get isCloudConfigured => _apiKey.isNotEmpty;

  @override
  Future<TerraAiReply> ask({
    required String question,
    required TerraSensorContext context,
    required List<AiChatMessage> recentMessages,
  }) async {
    final trimmed = question.trim();
    if (!isTopicRelevantToTerra(trimmed)) {
      return TerraAiReply(
        text: TerraLocalAdvisor.respond(question: trimmed, context: context),
        source: AiReplySource.localFallback,
      );
    }

    if (!isCloudConfigured) {
      return TerraAiReply(
        text: TerraLocalAdvisor.respond(question: trimmed, context: context),
        source: AiReplySource.localFallback,
      );
    }

    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/$model:generateContent',
    );
    final payload = _buildPayload(
      question: trimmed,
      context: context,
      recentMessages: recentMessages,
    );

    try {
      final response = await _postJson(
        uri,
        headers: <String, String>{
          'Content-Type': 'application/json; charset=utf-8',
          'x-goog-api-key': _apiKey,
        },
        body: jsonEncode(payload),
      );

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final extracted = _extractReplyText(response.body);
        if (extracted != null && extracted.isNotEmpty) {
          return TerraAiReply(text: extracted, source: AiReplySource.gemini);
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

    return TerraAiReply(
      text: TerraLocalAdvisor.respond(question: trimmed, context: context),
      source: AiReplySource.localFallback,
      fallbackNotice:
          'Koneksi ke layanan Gemini sedang tidak tersedia. Menampilkan analisis lokal dari data sensor terakhir.',
    );
  }

  Map<String, Object?> _buildPayload({
    required String question,
    required TerraSensorContext context,
    required List<AiChatMessage> recentMessages,
  }) {
    final historyWindow = recentMessages.length <= 6
        ? recentMessages
        : recentMessages.sublist(recentMessages.length - 6);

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
          <String, String>{
            'text':
                '[KONTEKS SENSOR TERRA TERKINI]\n'
                '${context.toPromptContext()}\n\n'
                '[PERTANYAAN PENGGUNA]\n'
                '$question',
          },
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
        'maxOutputTokens': 650,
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
