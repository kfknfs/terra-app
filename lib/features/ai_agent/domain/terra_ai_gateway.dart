import 'package:flutter/foundation.dart';

import 'geo_actions.dart';
import 'terra_ai_models.dart';
import 'terra_local_advisor.dart';

/// Hasil balasan dari [TerraAiGateway].
@immutable
class TerraAiReply {
  const TerraAiReply({
    required this.text,
    required this.source,
    this.fallbackNotice,
    this.actions = const [],
  });

  final String text;
  final AiReplySource source;
  final String? fallbackNotice;
  final List<GeoAction> actions;
}

/// Kontrak layanan AI TERRA agar mudah diganti dan diuji tanpa panggilan jaringan.
abstract interface class TerraAiGateway {
  bool get isCloudConfigured;

  Future<TerraAiReply> ask({
    required String question,
    required TerraSensorContext context,
    required List<AiChatMessage> recentMessages,
  });
}

/// Implementasi lokal murni untuk unit/widget test dan lingkungan tanpa kunci API.
class LocalOnlyTerraAiGateway implements TerraAiGateway {
  const LocalOnlyTerraAiGateway();

  @override
  bool get isCloudConfigured => false;

  @override
  Future<TerraAiReply> ask({
    required String question,
    required TerraSensorContext context,
    required List<AiChatMessage> recentMessages,
  }) async {
    final rich = TerraLocalAdvisor.respondRich(
      question: question,
      context: context,
    );
    return TerraAiReply(
      text: rich.text,
      source: AiReplySource.localFallback,
      actions: rich.actions,
    );
  }
}
