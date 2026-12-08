import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/motion/terra_motion.dart';
import '../../../core/theme/terra_palette.dart';
import '../../../core/utils/number_format.dart';
import '../../auth/domain/app_user.dart';
import '../../dashboard/domain/dashboard_condition.dart';
import '../../dashboard/domain/realtime_telemetry.dart';
import '../../dashboard/presentation/dashboard_style.dart';
import '../../dashboard/presentation/widgets/dashboard_header.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../domain/terra_ai_models.dart';
import '../providers/ai_agent_providers.dart';
import 'widgets/geo_mascot_avatar.dart';

/// Tab Asisten AI TERRA (Geo) untuk analisis kondisi real-time dan mitigasi.
class AiAgentScreen extends ConsumerStatefulWidget {
  const AiAgentScreen({super.key, required this.user, this.onOpenAbout});

  final AppUser user;
  final VoidCallback? onOpenAbout;

  @override
  ConsumerState<AiAgentScreen> createState() => _AiAgentScreenState();
}

class _AiAgentScreenState extends ConsumerState<AiAgentScreen> {
  static const List<String> _quickPrompts = [
    'Analisis kondisi saat ini',
    'Langkah mitigasi sekarang',
    'Ringkas riwayat 24 jam',
    'Jelaskan ambang sensor',
  ];

  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  Timer? _draftSaveTimer;
  bool _draftRestoredBanner = false;

  @override
  void initState() {
    super.initState();
    final saved = ref
        .read(aiDraftStorageProvider)
        .readDraft(now: ref.read(clockProvider)());
    if (saved != null && saved.text.isNotEmpty) {
      _inputController.text = saved.text;
      _draftRestoredBanner = true;
    }
    _inputController.addListener(_onDraftChanged);
  }

  @override
  void dispose() {
    _draftSaveTimer?.cancel();
    _inputController.removeListener(_onDraftChanged);
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onDraftChanged() {
    _draftSaveTimer?.cancel();
    final currentText = _inputController.text;
    if (currentText.trim().isEmpty && _draftRestoredBanner && mounted) {
      setState(() => _draftRestoredBanner = false);
    }
    _draftSaveTimer = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) {
        return;
      }
      unawaited(
        ref
            .read(aiDraftStorageProvider)
            .writeDraft(_inputController.text, now: ref.read(clockProvider)()),
      );
    });
  }

  void _scrollToBottomSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) {
        return;
      }
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: TerraMotion.duration(context, TerraMotion.medium),
        curve: TerraMotion.curveOut,
      );
    });
  }

  void _clearDraft() {
    _draftSaveTimer?.cancel();
    _inputController.clear();
    if (_draftRestoredBanner && mounted) {
      setState(() => _draftRestoredBanner = false);
    }
    unawaited(ref.read(aiDraftStorageProvider).clearDraft());
  }

  void _submitText([String? overrideText]) {
    final text = (overrideText ?? _inputController.text).trim();
    if (text.isEmpty) {
      return;
    }
    if (overrideText == null) {
      _clearDraft();
    }
    unawaited(ref.read(aiAgentControllerProvider.notifier).sendMessage(text));
  }

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final (condition, telemetry) = ref.watch(
      dashboardViewModelProvider.select((s) => (s.condition, s.telemetry)),
    );
    final aiState = ref.watch(aiAgentControllerProvider);
    final gateway = ref.watch(terraAiGatewayProvider);
    final isSensorFault = telemetry?.isSensorFault ?? false;

    ref.listen<int>(
      aiAgentControllerProvider.select((s) => s.messages.length),
      (prev, next) {
        if (next != prev) {
          _scrollToBottomSoon();
        }
      },
    );
    ref.listen<bool>(aiAgentControllerProvider.select((s) => s.isLoading), (
      prev,
      next,
    ) {
      if (next && prev != next) {
        _scrollToBottomSoon();
      }
    });

    final isDark = palette.brightness == Brightness.dark;
    final userBubbleBg = isDark
        ? const Color(0xFF1D4ED8)
        : const Color(0xFF2563EB);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: dashboardPageGradient(palette, condition),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: DashboardHeader(
                user: widget.user,
                condition: condition,
                onAvatarTap: widget.onOpenAbout,
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _ContextBanner(
                condition: condition,
                telemetry: telemetry,
                includeLiveContext: aiState.includeLiveContext,
                isCloudConfigured: gateway.isCloudConfigured,
                onToggleContext: () => ref
                    .read(aiAgentControllerProvider.notifier)
                    .toggleIncludeLiveContext(),
                onReset: () {
                  _clearDraft();
                  ref
                      .read(aiAgentControllerProvider.notifier)
                      .clearConversation();
                },
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _SafetyDisclaimerStrip(palette: palette),
            ),
            if (aiState.errorBanner != null) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _FallbackBanner(
                  message: aiState.errorBanner!,
                  onRetry: () => unawaited(
                    ref.read(aiAgentControllerProvider.notifier).retryLast(),
                  ),
                  onDismiss: () => ref
                      .read(aiAgentControllerProvider.notifier)
                      .dismissErrorBanner(),
                ),
              ),
            ],
            Expanded(
              child: ListView.separated(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                itemCount:
                    aiState.messages.length + (aiState.isLoading ? 1 : 0),
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  if (index >= aiState.messages.length) {
                    return _LoadingBubble(
                      palette: palette,
                      condition: condition,
                      isSensorFault: isSensorFault,
                    );
                  }
                  final message = aiState.messages[index];
                  return TerraFadeSlideIn(
                    key: ValueKey<String>('bubble-${message.id}'),
                    animate: message.id != 'welcome',
                    offsetY: 6,
                    duration: TerraMotion.medium,
                    child: _ChatBubble(
                      message: message,
                      palette: palette,
                      userBubbleBg: userBubbleBg,
                      condition: condition,
                      isSensorFault: isSensorFault,
                    ),
                  );
                },
              ),
            ),
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _quickPrompts.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final prompt = _quickPrompts[index];
                  return TerraTapScale(
                    enabled: !aiState.isLoading,
                    child: ActionChip(
                      onPressed: aiState.isLoading
                          ? null
                          : () => _submitText(prompt),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      backgroundColor: colors.card,
                      side: BorderSide(color: colors.cardBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      label: Text(
                        prompt,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            if (_draftRestoredBanner)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surfaceMuted,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colors.cardBorder),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.restore_rounded,
                        size: 15,
                        color: palette.accent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Draf pesan dipulihkan',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: palette.textSecondary,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: _clearDraft,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          'Hapus Draf',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: palette.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
              decoration: BoxDecoration(
                color: colors.card,
                border: Border(top: BorderSide(color: palette.line)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      enabled: !aiState.isLoading,
                      minLines: 1,
                      maxLines: 3,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _submitText(),
                      style: TextStyle(
                        fontSize: 13.5,
                        color: palette.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Tanya Geo soal kondisi lereng...',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: palette.textMuted,
                        ),
                        filled: true,
                        fillColor: colors.surfaceMuted,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: colors.cardBorder),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: colors.cardBorder),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(
                            color: palette.accent,
                            width: 1.4,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TerraTapScale(
                    enabled: !aiState.isLoading,
                    child: Semantics(
                      button: true,
                      label: 'Kirim pesan',
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: FilledButton(
                          onPressed: aiState.isLoading ? null : _submitText,
                          style: FilledButton.styleFrom(
                            backgroundColor: userBubbleBg,
                            foregroundColor: Colors.white,
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Icon(Icons.send_rounded, size: 20),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContextBanner extends StatelessWidget {
  const _ContextBanner({
    required this.condition,
    required this.telemetry,
    required this.includeLiveContext,
    required this.isCloudConfigured,
    required this.onToggleContext,
    required this.onReset,
  });

  final DashboardCondition condition;
  final RealtimeTelemetry? telemetry;
  final bool includeLiveContext;
  final bool isCloudConfigured;
  final VoidCallback onToggleContext;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;
    final t = telemetry;
    final isSensorFault = t?.isSensorFault ?? false;
    final dotColor = condition.textColor(palette);

    final statusSummary = condition.isLive && t != null
        ? '${isSensorFault ? "FAULT" : condition.heroTitle} '
              '\u00B7 ${formatAngle(t.effectiveTilt)} '
              '\u00B7 ${formatPercent(t.moisture)}'
        : condition.heroTitle;

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 8),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GeoMascotAvatar(
                condition: condition,
                isSensorFault: isSensorFault,
                size: 46,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            'Geo \u00B7 Asisten TERRA',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.15,
                              fontWeight: FontWeight.w700,
                              color: palette.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: colors.chipSurface,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: colors.chipBorder),
                          ),
                          child: Text(
                            isCloudConfigured ? 'Gemini AI' : 'Mode Lokal',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: palette.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          width: 6.5,
                          height: 6.5,
                          decoration: BoxDecoration(
                            color: dotColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            statusSummary,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: palette.textSecondary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: onReset,
                tooltip: 'Mulai ulang percakapan',
                icon: Icon(
                  Icons.refresh_rounded,
                  size: 18,
                  color: palette.textMuted,
                ),
                style: IconButton.styleFrom(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: EdgeInsets.zero,
                ),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 56, right: 8),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onToggleContext,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 4,
                    horizontal: 1,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        includeLiveContext
                            ? Icons.check_box_rounded
                            : Icons.check_box_outline_blank_rounded,
                        size: 15,
                        color: includeLiveContext
                            ? palette.accent
                            : palette.textMuted,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Sertakan data sensor & riwayat 24 jam',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: palette.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SafetyDisclaimerStrip extends StatelessWidget {
  const _SafetyDisclaimerStrip({required this.palette});

  final TerraPalette palette;

  @override
  Widget build(BuildContext context) {
    final colors = palette.dashboard;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.shield_outlined, size: 15, color: palette.textMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Asisten edukasi & analisis cepat. Saat darurat, selalu '
              'utamakan alarm utama TERRA, sirene alat, dan arahan BPBD.',
              style: TextStyle(
                fontSize: 10.5,
                height: 1.35,
                color: palette.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FallbackBanner extends StatelessWidget {
  const _FallbackBanner({
    required this.message,
    required this.onRetry,
    required this.onDismiss,
  });

  final String message;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final colors = palette.dashboard;

    return Container(
      padding: const EdgeInsets.fromLTRB(11, 8, 6, 8),
      decoration: BoxDecoration(
        color: colors.warningSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.warningText.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.wifi_off_rounded,
            size: 16,
            color: palette.warningText,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 11,
                height: 1.35,
                color: palette.textPrimary,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: palette.warningText,
              minimumSize: const Size(52, 36),
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text(
              'Coba lagi',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: Icon(Icons.close_rounded, size: 16, color: palette.textMuted),
            tooltip: 'Tutup pesan',
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  const _ChatBubble({
    required this.message,
    required this.palette,
    required this.userBubbleBg,
    required this.condition,
    required this.isSensorFault,
  });

  final AiChatMessage message;
  final TerraPalette palette;
  final Color userBubbleBg;
  final DashboardCondition condition;
  final bool isSensorFault;

  @override
  Widget build(BuildContext context) {
    final colors = palette.dashboard;
    final isUser = message.isUser;
    final metaLabel = isUser
        ? formatClock(message.timestamp, withSeconds: false)
        : 'Geo \u00B7 '
              '${message.source == AiReplySource.gemini ? "Gemini AI" : "Analisis Lokal"} '
              '\u00B7 ${formatClock(message.timestamp, withSeconds: false)}';

    final bubble = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: isUser ? 280 : 272),
      child: Container(
        padding: const EdgeInsets.fromLTRB(13, 10, 13, 8),
        decoration: BoxDecoration(
          color: isUser ? userBubbleBg : colors.card,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 5),
            bottomRight: Radius.circular(isUser ? 5 : 18),
          ),
          border: isUser ? null : Border.all(color: colors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message.text,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: isUser ? Colors.white : palette.textPrimary,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              metaLabel,
              style: TextStyle(
                fontSize: 10,
                color: isUser
                    ? Colors.white.withValues(alpha: 0.80)
                    : palette.textMuted,
              ),
            ),
          ],
        ),
      ),
    );

    if (isUser) {
      return Align(alignment: Alignment.centerRight, child: bubble);
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GeoMascotAvatar(
          condition: condition,
          isSensorFault: isSensorFault,
          size: 28,
        ),
        const SizedBox(width: 8),
        Flexible(child: bubble),
      ],
    );
  }
}

class _LoadingBubble extends StatelessWidget {
  const _LoadingBubble({
    required this.palette,
    required this.condition,
    required this.isSensorFault,
  });

  final TerraPalette palette;
  final DashboardCondition condition;
  final bool isSensorFault;

  @override
  Widget build(BuildContext context) {
    final colors = palette.dashboard;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GeoMascotAvatar(
          condition: condition,
          isSensorFault: isSensorFault,
          size: 28,
        ),
        const SizedBox(width: 8),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 272),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
              decoration: BoxDecoration(
                color: colors.card,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(5),
                  bottomRight: Radius.circular(18),
                ),
                border: Border.all(color: colors.cardBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: palette.accent,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Flexible(
                    child: Text(
                      'Menganalisis data sensor...',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: palette.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
