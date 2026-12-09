import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/motion/terra_motion.dart';
import '../../../core/theme/terra_palette.dart';
import '../../../core/theme/terra_typography.dart';
import '../../../core/utils/number_format.dart';
import '../../auth/domain/app_user.dart';
import '../../dashboard/domain/dashboard_condition.dart';
import '../../dashboard/domain/realtime_telemetry.dart';
import '../../dashboard/presentation/dashboard_style.dart';
import '../../dashboard/providers/dashboard_providers.dart';
import '../domain/geo_actions.dart';
import '../domain/terra_ai_models.dart';
import '../providers/ai_agent_providers.dart';
import '../providers/geo_companion_providers.dart';
import 'widgets/geo_mascot_avatar.dart';

/// Membuka chat Geo sebagai sheet di atas layar mana pun. Aksi yang dipilih
/// pada gelembung ditutup lebih dulu, lalu diteruskan ke [onActionSelected].
Future<void> showGeoChatSheet(
  BuildContext context, {
  required AppUser user,
  required ValueChanged<GeoAction> onActionSelected,
}) {
  final palette = TerraPalette.of(context);
  final container = ProviderScope.containerOf(context, listen: false);
  container.read(geoCompanionControllerProvider.notifier).setChatOpen(true);
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: palette.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    clipBehavior: Clip.antiAlias,
    builder: (sheetContext) {
      final media = MediaQuery.of(sheetContext);
      final available = media.size.height - media.viewInsets.bottom - media.padding.top - 8;
      return Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: SizedBox(
          height: math.min(media.size.height * 0.78, available),
          child: AiAgentScreen(
            user: user,
            isSheet: true,
            onClose: () => Navigator.of(sheetContext).pop(),
            onActionSelected: (action) {
              Navigator.of(sheetContext).pop();
              onActionSelected(action);
            },
          ),
        ),
      );
    },
  ).whenComplete(() {
    container.read(geoCompanionControllerProvider.notifier).setChatOpen(false);
  });
}

/// Tab Asisten AI TERRA (Geo) ber-layout konsol analis lapangan:
/// 1 bar header Geo ringkas + ruang chat lega dengan gelembung percakapan
/// hangat + starter prompts hanya di awal percakapan + pemformatan balasan
/// terstruktur.
class AiAgentScreen extends ConsumerStatefulWidget {
  const AiAgentScreen({
    super.key,
    required this.user,
    this.onOpenAbout,
    this.isSheet = false,
    this.onClose,
    this.onActionSelected,
  });

  final AppUser user;
  final VoidCallback? onOpenAbout;

  /// Tampil sebagai isi sheet chat melayang: ada pegangan tarik dan tombol tutup.
  final bool isSheet;
  final VoidCallback? onClose;
  final ValueChanged<GeoAction>? onActionSelected;

  @override
  ConsumerState<AiAgentScreen> createState() => _AiAgentScreenState();
}

class _AiAgentScreenState extends ConsumerState<AiAgentScreen> {
  static const List<String> _quickPrompts = [
    'Perkiraan kondisi hari ini',
    'Analisis kondisi saat ini',
    'Tur fitur TERRA',
    'Langkah mitigasi sekarang',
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
    if (ref.read(aiAgentControllerProvider).messages.length > 1) {
      _scrollToBottomSoon(jump: true);
    }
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

  void _scrollToBottomSoon({bool jump = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) {
        return;
      }
      final target = _scrollController.position.maxScrollExtent;
      final duration = TerraMotion.duration(context, TerraMotion.medium);
      if (jump || duration <= Duration.zero) {
        _scrollController.jumpTo(target);
      } else {
        _scrollController.animateTo(
          target,
          duration: duration,
          curve: TerraMotion.curveOut,
        );
      }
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
    final (condition, telemetry) = ref.watch(
      dashboardViewModelProvider.select((s) => (s.condition, s.telemetry)),
    );
    final aiState = ref.watch(aiAgentControllerProvider);
    final gateway = ref.watch(terraAiGatewayProvider);
    final isSensorFault = telemetry?.isSensorFault ?? false;
    final showStarterPrompts = aiState.messages.length <= 1;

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

    return ColoredBox(
      color: palette.background,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (widget.isSheet)
              Padding(
                padding: const EdgeInsets.only(top: 10, bottom: 2),
                child: Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: palette.line,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
            _GeoConsoleHeader(
              condition: condition,
              telemetry: telemetry,
              includeLiveContext: aiState.includeLiveContext,
              isCloudConfigured: gateway.isCloudConfigured,
              onClose: widget.isSheet ? widget.onClose : null,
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
            if (aiState.errorBanner != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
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
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                children: [
                  for (var i = 0; i < aiState.messages.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    TerraFadeSlideIn(
                      key: ValueKey<String>('bubble-${aiState.messages[i].id}'),
                      animate: aiState.messages[i].id != 'welcome',
                      offsetY: 6,
                      duration: TerraMotion.medium,
                      child: _ChatBubble(
                        message: aiState.messages[i],
                        palette: palette,
                        condition: condition,
                        isSensorFault: isSensorFault,
                        isWelcome: aiState.messages[i].id == 'welcome',
                        onActionSelected: widget.onActionSelected,
                      ),
                    ),
                  ],
                  if (aiState.isLoading) ...[
                    const SizedBox(height: 12),
                    _LoadingBubble(
                      palette: palette,
                      condition: condition,
                      isSensorFault: isSensorFault,
                    ),
                  ],
                  if (showStarterPrompts) ...[
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          size: 14,
                          color: palette.textMuted,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'Saat darurat, utamakan alarm utama TERRA, sirene '
                            'alat, dan arahan BPBD.',
                            style: TerraTypography.caption(
                              palette.textMuted,
                              size: 11.5,
                              height: 1.38,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final prompt in _quickPrompts)
                          TerraTapScale(
                            enabled: !aiState.isLoading,
                            child: OutlinedButton(
                              onPressed: aiState.isLoading
                                  ? null
                                  : () => _submitText(prompt),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 38),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 7,
                                ),
                                backgroundColor: palette.surface,
                                foregroundColor: palette.textPrimary,
                                side: BorderSide(color: palette.line),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                              child: Text(
                                prompt,
                                style: TerraTypography.caption(
                                  palette.textPrimary,
                                  size: 11.5,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (_draftRestoredBanner)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
                decoration: BoxDecoration(
                  color: palette.surfaceAlt,
                  border: Border(top: BorderSide(color: palette.line)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.restore_rounded,
                      size: 14,
                      color: palette.textMuted,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'Draf pesan dipulihkan',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TerraTypography.caption(
                          palette.textSecondary,
                          size: 11.5,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _clearDraft,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 36),
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Hapus Draf',
                        style: TerraTypography.caption(
                          palette.textPrimary,
                          size: 11.5,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              decoration: BoxDecoration(
                color: palette.surface,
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
                      style: TerraTypography.body(
                        palette.textPrimary,
                        size: 13.5,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Tanya Geo soal kondisi lereng...',
                        hintStyle: TerraTypography.body(
                          palette.textMuted,
                          size: 13,
                        ),
                        filled: true,
                        fillColor: palette.surfaceAlt,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: palette.line),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(color: palette.line),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: palette.textPrimary,
                            width: 1.2,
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
                        width: 46,
                        height: 46,
                        child: FilledButton(
                          onPressed: aiState.isLoading ? null : _submitText,
                          style: FilledButton.styleFrom(
                            backgroundColor: palette.ctaBackground,
                            foregroundColor: palette.ctaForeground,
                            padding: EdgeInsets.zero,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Icon(Icons.send_rounded, size: 19),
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

/// Header konsol Geo tunggal yang menggabungkan identitas maskot, mode AI,
/// ringkasan live sensor, toggle konteks, dan tombol reset.
class _GeoConsoleHeader extends StatelessWidget {
  const _GeoConsoleHeader({
    required this.condition,
    required this.telemetry,
    required this.includeLiveContext,
    required this.isCloudConfigured,
    required this.onToggleContext,
    required this.onReset,
    this.onClose,
  });

  final DashboardCondition condition;
  final RealtimeTelemetry? telemetry;
  final bool includeLiveContext;
  final bool isCloudConfigured;
  final VoidCallback onToggleContext;
  final VoidCallback onReset;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final t = telemetry;
    final isSensorFault = t?.isSensorFault ?? false;
    final dotColor = condition.textColor(palette);

    final statusSummary = condition.isLive && t != null
        ? '${isSensorFault ? "FAULT" : condition.heroTitle} · '
              '${formatAngle(t.effectiveTilt)} · '
              '${formatPercent(t.moisture)}'
        : condition.heroTitle;

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(bottom: BorderSide(color: palette.line)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 6, 8),
            child: Row(
              children: [
                GeoMascotAvatar(
                  condition: condition,
                  isSensorFault: isSensorFault,
                  size: 38,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Geo',
                            style: TerraTypography.section(
                              palette.textPrimary,
                              size: 15,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              isCloudConfigured ? 'Gemini AI' : 'Mode Lokal',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TerraTypography.monoLabel(
                                palette.textMuted,
                                size: 10.5,
                                weight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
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
                              style: TerraTypography.monoLabel(
                                palette.textSecondary,
                                size: 11,
                                weight: FontWeight.w500,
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
                    size: 19,
                    color: palette.textMuted,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                ),
                if (onClose != null)
                  IconButton(
                    onPressed: onClose,
                    tooltip: 'Tutup chat Geo',
                    icon: Icon(
                      Icons.close_rounded,
                      size: 20,
                      color: palette.textMuted,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                  ),
              ],
            ),
          ),
          Divider(height: 1, thickness: 1, color: palette.line),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onToggleContext,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 7,
                ),
                child: Row(
                  children: [
                    Icon(
                      includeLiveContext
                          ? Icons.check_box_rounded
                          : Icons.check_box_outline_blank_rounded,
                      size: 16,
                      color: includeLiveContext
                          ? palette.textPrimary
                          : palette.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Sertakan data sensor & riwayat 24 jam',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TerraTypography.caption(
                          includeLiveContext
                              ? palette.textSecondary
                              : palette.textMuted,
                          size: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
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
      padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
      decoration: BoxDecoration(
        color: colors.warningSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: palette.warningText.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.wifi_off_rounded, size: 16, color: palette.warningText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TerraTypography.caption(palette.textPrimary, size: 11.5),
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
    required this.condition,
    required this.isSensorFault,
    required this.isWelcome,
    this.onActionSelected,
  });

  final AiChatMessage message;
  final TerraPalette palette;
  final DashboardCondition condition;
  final bool isSensorFault;
  final bool isWelcome;
  final ValueChanged<GeoAction>? onActionSelected;

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final clock = formatClock(message.timestamp, withSeconds: false);
    final metaLabel = isUser
        ? clock
        : isWelcome
        ? 'Geo · Asisten TERRA · $clock'
        : message.source == AiReplySource.gemini
        ? 'Geo · Gemini AI · $clock'
        : 'Geo · Analisis Lokal · $clock';

    final bubble = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: isUser ? 290 : 282),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 11, 14, 9),
        decoration: BoxDecoration(
          color: isUser ? palette.ctaBackground : palette.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 5),
            bottomRight: Radius.circular(isUser ? 5 : 18),
          ),
          border: isUser ? null : Border.all(color: palette.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isWelcome) ...[
              Row(
                children: [
                  Icon(
                    Icons.auto_awesome_rounded,
                    size: 14,
                    color: palette.accent,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Sapaan Geo',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TerraTypography.caption(
                        palette.accent,
                        size: 11.5,
                      ).copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
            ],
            if (isUser)
              Text(
                message.text,
                style: TerraTypography.body(
                  palette.ctaForeground,
                  size: 13.5,
                  height: 1.45,
                ),
              )
            else
              _FormattedDispatchText(text: message.text, palette: palette),
            if (!isUser && message.actions.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final action in message.actions)
                    _GeoActionChip(
                      action: action,
                      palette: palette,
                      onTap: onActionSelected == null
                          ? null
                          : () => onActionSelected!(action),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 5),
            Text(
              metaLabel,
              style: TerraTypography.monoLabel(
                isUser
                    ? palette.ctaForeground.withValues(alpha: 0.78)
                    : palette.textMuted,
                size: 10,
                weight: FontWeight.w500,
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
          size: 30,
        ),
        const SizedBox(width: 8),
        Flexible(child: bubble),
      ],
    );
  }
}

/// Merender teks balasan AI dengan dukungan ringan `**tebal**` tanpa package baru.
class _FormattedDispatchText extends StatelessWidget {
  const _FormattedDispatchText({required this.text, required this.palette});

  final String text;
  final TerraPalette palette;

  @override
  Widget build(BuildContext context) {
    final base = TerraTypography.body(
      palette.textPrimary,
      size: 13.5,
      height: 1.48,
    );
    final bold = base.copyWith(fontWeight: FontWeight.w700);
    final parts = text.split('**');

    if (parts.length < 3) {
      return Text(text, style: base);
    }

    return RichText(
      text: TextSpan(
        style: base,
        children: [
          for (var i = 0; i < parts.length; i++)
            TextSpan(text: parts[i], style: i.isOdd ? bold : base),
        ],
      ),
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
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GeoMascotAvatar(
          condition: condition,
          isSensorFault: isSensorFault,
          size: 30,
        ),
        const SizedBox(width: 8),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 282),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(18),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(5),
                  bottomRight: Radius.circular(18),
                ),
                border: Border.all(color: palette.line),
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
                      style: TerraTypography.caption(
                        palette.textSecondary,
                        size: 12.5,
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

/// Tombol aksi Geo di bawah gelembung balasan, mis. Tunjukkan di layar.
class _GeoActionChip extends StatelessWidget {
  const _GeoActionChip({
    required this.action,
    required this.palette,
    required this.onTap,
  });

  final GeoAction action;
  final TerraPalette palette;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return TerraTapScale(
      enabled: onTap != null,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(
          action.isTour ? Icons.route_rounded : Icons.ads_click_rounded,
          size: 16,
        ),
        label: Text(
          action.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TerraTypography.caption(
            palette.accent,
            size: 12,
          ).copyWith(fontWeight: FontWeight.w600),
        ),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 40),
          foregroundColor: palette.accent,
          backgroundColor: palette.surface,
          side: BorderSide(color: palette.accent.withValues(alpha: 0.45)),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}
