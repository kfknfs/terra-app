import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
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
import '../domain/geo_motion_spec.dart';
import '../domain/terra_ai_models.dart';
import '../providers/ai_agent_providers.dart';
import '../providers/geo_companion_providers.dart';
import 'widgets/geo_mascot_avatar.dart';

/// Membuka chat Geo sebagai sheet yang ditarik langsung oleh Geo dari dock.
/// Aksi yang dipilih pada gelembung ditutup lebih dulu, lalu diteruskan ke
/// [onActionSelected].
Future<void> showGeoChatSheet(
  BuildContext context, {
  required AppUser user,
  required ValueChanged<GeoAction> onActionSelected,
  Offset? originCenter,
}) {
  final container = ProviderScope.containerOf(context, listen: false);
  container.read(geoCompanionControllerProvider.notifier).setChatOpen(true);
  final disableAnim = MediaQuery.disableAnimationsOf(context);
  return Navigator.of(context, rootNavigator: true)
      .push<void>(
        _GeoPullChatRoute(
          user: user,
          onActionSelected: onActionSelected,
          originCenter: originCenter,
          disableAnimations: disableAnim,
        ),
      )
      .whenComplete(() {
        container
            .read(geoCompanionControllerProvider.notifier)
            .setChatOpen(false);
      });
}

class _GeoPullChatRoute extends PopupRoute<void> {
  _GeoPullChatRoute({
    required this.user,
    required this.onActionSelected,
    required this.originCenter,
    required this.disableAnimations,
  });

  final AppUser user;
  final ValueChanged<GeoAction> onActionSelected;
  final Offset? originCenter;
  final bool disableAnimations;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  String? get barrierLabel => 'Tutup chat Geo';

  @override
  Duration get transitionDuration =>
      disableAnimations ? Duration.zero : GeoMotionSpec.chatPullInDuration;

  @override
  Duration get reverseTransitionDuration =>
      disableAnimations ? Duration.zero : GeoMotionSpec.chatPullOutDuration;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return _GeoPullChatOverlay(
      animation: animation,
      user: user,
      originCenter: originCenter,
      disableAnimations: disableAnimations,
      onActionSelected: onActionSelected,
    );
  }
}

class _GeoPullChatOverlay extends ConsumerStatefulWidget {
  const _GeoPullChatOverlay({
    required this.animation,
    required this.user,
    required this.originCenter,
    required this.disableAnimations,
    required this.onActionSelected,
  });

  final Animation<double> animation;
  final AppUser user;
  final Offset? originCenter;
  final bool disableAnimations;
  final ValueChanged<GeoAction> onActionSelected;

  @override
  ConsumerState<_GeoPullChatOverlay> createState() =>
      _GeoPullChatOverlayState();
}

class _GeoPullChatOverlayState extends ConsumerState<_GeoPullChatOverlay>
    with SingleTickerProviderStateMixin {
  final GlobalKey _sheetKey = GlobalKey();
  final GlobalKey _headerGeoKey = GlobalKey();
  late final ValueNotifier<double> _headerGeoOpacity;
  late final AnimationController _dragReset;

  double _dragOffset = 0;
  double _dragResetFrom = 0;
  double _closeBaseDrag = 0;
  Offset? _headerLocalCenter;
  Offset? _lastGeoPos;
  double _lastGeoSize = GeoMotionSpec.dockSize;
  double _lastGeoBlend = 1.0;
  Offset? _closeStartPos;
  double? _closeStartSize;
  double? _closeStartBlend;

  @override
  void initState() {
    super.initState();
    final initialVisible =
        widget.disableAnimations || widget.animation.value >= 0.999;
    _headerGeoOpacity = ValueNotifier<double>(initialVisible ? 1.0 : 0.0);
    _dragReset = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    )..addListener(_onDragResetTick);
    widget.animation.addListener(_syncHeaderOpacity);
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureHeaderGeo());
  }

  @override
  void dispose() {
    widget.animation.removeListener(_syncHeaderOpacity);
    _dragReset.dispose();
    _headerGeoOpacity.dispose();
    super.dispose();
  }

  void _onDragResetTick() {
    if (!mounted) {
      return;
    }
    final t = Curves.easeOutCubic.transform(_dragReset.value);
    setState(() => _dragOffset = _dragResetFrom * (1.0 - t));
  }

  void _syncHeaderOpacity() {
    final t = widget.animation.value.clamp(0.0, 1.0);
    final showHeader = widget.disableAnimations || t >= 0.999;
    final next = showHeader ? 1.0 : 0.0;
    if (_headerGeoOpacity.value != next) {
      _headerGeoOpacity.value = next;
    }
  }

  void _measureHeaderGeo() {
    if (!mounted) {
      return;
    }
    final sheetBox = _sheetKey.currentContext?.findRenderObject();
    final headerBox = _headerGeoKey.currentContext?.findRenderObject();
    if (sheetBox is! RenderBox ||
        headerBox is! RenderBox ||
        !sheetBox.hasSize ||
        !headerBox.hasSize) {
      return;
    }
    final local = headerBox.localToGlobal(
      headerBox.size.center(Offset.zero),
      ancestor: sheetBox,
    );
    if (_headerLocalCenter != local) {
      _headerLocalCenter = local;
    }
  }

  void _dismissSheet() {
    _measureHeaderGeo();
    _closeBaseDrag = _dragOffset;
    if (widget.animation.value < 0.999 && _lastGeoPos != null) {
      _closeStartPos = _lastGeoPos;
      _closeStartSize = _lastGeoSize;
      _closeStartBlend = _lastGeoBlend;
    } else {
      _closeStartPos = null;
      _closeStartSize = null;
      _closeStartBlend = null;
    }
    _dragReset.stop();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final (condition, isFault) = ref.watch(
      dashboardViewModelProvider.select(
        (s) => (s.condition, s.telemetry?.isSensorFault ?? false),
      ),
    );
    final media = MediaQuery.of(context);
    final screen = media.size;
    final available =
        screen.height - media.viewInsets.bottom - media.padding.top - 8;
    final sheetHeight = math.min(screen.height * 0.78, available);
    final disableAnim =
        widget.disableAnimations || MediaQuery.disableAnimationsOf(context);

    // Subtree chat dibungkus RepaintBoundary dan diteruskan sebagai child
    // statis AnimatedBuilder agar isi chat tidak di-rebuild 60x per detik
    // selama transisi buka/tutup.
    final sheetContent = RepaintBoundary(
      child: KeyedSubtree(
        key: _sheetKey,
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          child: ColoredBox(
            color: palette.surface,
            child: Stack(
              children: [
                AiAgentScreen(
                  user: widget.user,
                  isSheet: true,
                  headerGeoOpacityListenable: _headerGeoOpacity,
                  headerGeoKey: _headerGeoKey,
                  onClose: _dismissSheet,
                  onActionSelected: (action) {
                    _dismissSheet();
                    widget.onActionSelected(action);
                  },
                ),
                Positioned(
                  top: 0,
                  left: 44,
                  right: 44,
                  height: 28,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onVerticalDragStart: (_) {
                      if (_dragReset.isAnimating) {
                        _dragReset.stop();
                      }
                    },
                    onVerticalDragUpdate: (details) {
                      setState(() {
                        _dragOffset = math.max(
                          0,
                          _dragOffset + details.delta.dy,
                        );
                      });
                    },
                    onVerticalDragEnd: (details) {
                      final velocity = details.velocity.pixelsPerSecond.dy;
                      if (_dragOffset > 84 || velocity > 320) {
                        _dismissSheet();
                      } else if (_dragOffset > 0) {
                        if (disableAnim) {
                          setState(() => _dragOffset = 0);
                        } else {
                          _dragResetFrom = _dragOffset;
                          _dragReset.forward(from: 0);
                        }
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return AnimatedBuilder(
      animation: widget.animation,
      child: sheetContent,
      builder: (context, child) {
        final t = disableAnim ? 1.0 : widget.animation.value.clamp(0.0, 1.0);
        final animating = !disableAnim && t < 0.999;
        final isReversing =
            animating && widget.animation.status == AnimationStatus.reverse;

        final bottomEdge = screen.height - media.viewInsets.bottom;
        final sheetOpenTop = bottomEdge - sheetHeight;
        final headerLocal = _headerLocalCenter ?? const Offset(35, 45);
        final headerOpenPos = Offset(
          headerLocal.dx,
          sheetOpenTop + headerLocal.dy,
        );
        final dockPos = widget.originCenter ??
            Offset(
              screen.width -
                  GeoMotionSpec.dockMargin -
                  GeoMotionSpec.dockSize / 2,
              screen.height * 0.56,
            );
        final handleX = screen.width / 2;
        const pullClearance = 42.0;
        final catchPos = Offset(handleX, bottomEdge - pullClearance);

        double sheetDy;
        double effectiveScrimAlpha;
        var geoPos = dockPos;
        var geoSize = GeoMotionSpec.dockSize;
        var geoBlend = 1.0;
        var tilt = 0.0;
        var scaleX = 1.0;
        var scaleY = 1.0;
        var beamOpacity = 0.0;

        if (!animating) {
          sheetDy = _dragOffset;
          final dragRatio =
              (1.0 - _dragOffset / math.max(120.0, sheetHeight)).clamp(0.25, 1.0);
          effectiveScrimAlpha = 0.48 * dragRatio;
        } else if (isReversing) {
          // Tutup cepat dalam 1 lengkungan tinggi yang bersih: sheet meluncur
          // turun dari posisi drag terakhir sementara Geo melompat keluar
          // melewati tepi atas sheet langsung balik ke dock.
          final p = (1.0 - t).clamp(0.0, 1.0);
          final dropU = Curves.easeInCubic.transform((p / 0.78).clamp(0.0, 1.0));
          sheetDy = _closeBaseDrag + (sheetHeight - _closeBaseDrag) * dropU;
          effectiveScrimAlpha =
              0.48 * (1.0 - Curves.easeOut.transform(p)).clamp(0.0, 1.0);

          final arcU = Curves.easeOutCubic.transform(p);
          final startPos = _closeStartPos ??
              Offset(
                headerOpenPos.dx,
                headerOpenPos.dy + _closeBaseDrag,
              );
          final startSize = _closeStartSize ?? 38.0;
          final startBlend = _closeStartBlend ?? 0.0;
          geoPos = GeoMarkGeometry.flightPoint(
            startPos,
            dockPos,
            arcU,
            bow: -0.26,
          );
          tilt = GeoMotionSpec.flightTilt(startPos, dockPos, arcU);
          final hop = math.sin(arcU * math.pi);
          scaleY = 1.0 + 0.05 * hop;
          scaleX = 1.0 - 0.03 * hop;
          geoSize = startSize + (GeoMotionSpec.dockSize - startSize) * arcU;
          geoBlend = startBlend + (1.0 - startBlend) * arcU;
        } else {
          // Buka organik 4 ketukan kontinyu (C1-smooth tanpa patah kecepatan):
          // [0..0.24] meluncur ke pegangan -> [0.24..0.32] squash cengkeram ->
          // [0.32..0.82] tarik sheet kurva-S -> [0.82..1.00] hinggap halus di header.
          effectiveScrimAlpha = 0.48 * Curves.easeOut.transform(t);
          if (t <= 0.24) {
            sheetDy = sheetHeight;
            final u = Curves.easeInOutCubic.transform(t / 0.24);
            geoPos = GeoMarkGeometry.flightPoint(
              dockPos,
              catchPos,
              u,
              bow: -0.18,
            );
            tilt = GeoMotionSpec.flightTilt(dockPos, catchPos, u);
            geoSize = GeoMotionSpec.dockSize;
            geoBlend = 1.0;
          } else if (t <= 0.32) {
            final grabU = ((t - 0.24) / 0.08).clamp(0.0, 1.0);
            final peek = 10.0 * Curves.easeIn.transform(grabU);
            sheetDy = sheetHeight - peek;
            geoPos = Offset(handleX, bottomEdge - pullClearance - peek);
            final squash = math.sin(grabU * math.pi);
            scaleY = 1.0 - 0.11 * squash;
            scaleX = 1.0 + 0.08 * squash;
            beamOpacity = Curves.easeOut.transform(grabU) * 0.50;
            geoSize = GeoMotionSpec.dockSize;
            geoBlend = 1.0;
          } else if (t <= 0.82) {
            final liftU = ((t - 0.32) / 0.50).clamp(0.0, 1.0);
            final sheetT = Curves.easeInOutCubic.transform(liftU);
            sheetDy = (sheetHeight - 10.0) * (1.0 - sheetT);
            final sheetTop = sheetOpenTop + sheetDy;
            geoPos = Offset(handleX, sheetTop - pullClearance);
            final pullEnergy = math.sin(liftU * math.pi);
            beamOpacity = (0.50 * (1.0 - liftU) + 0.90 * pullEnergy)
                .clamp(0.0, 1.0);
            tilt = math.sin(liftU * math.pi * 2) * 0.04;
            scaleY = 1.0 + 0.07 * pullEnergy;
            scaleX = 1.0 - 0.04 * pullEnergy;
            geoSize =
                GeoMotionSpec.dockSize -
                10.0 * Curves.easeInOut.transform(liftU);
            geoBlend = 1.0;
          } else {
            sheetDy = 0;
            final u = Curves.easeInOutCubic.transform(
              ((t - 0.82) / 0.18).clamp(0.0, 1.0),
            );
            final fromPull = Offset(handleX, sheetOpenTop - pullClearance);
            geoPos = GeoMarkGeometry.flightPoint(
              fromPull,
              headerOpenPos,
              u,
              bow: -0.14,
            );
            tilt = GeoMotionSpec.flightTilt(fromPull, headerOpenPos, u);
            if (u > 0.65) {
              final settle = GeoMotionSpec.landingSettle((u - 0.65) / 0.35);
              scaleX = settle.scaleX;
              scaleY = settle.scaleY;
            }
            geoSize = 56.0 - 18.0 * u;
            geoBlend = 1.0 - u;
          }
          _lastGeoPos = geoPos;
          _lastGeoSize = geoSize;
          _lastGeoBlend = geoBlend;
        }

        final liveSheetTop = sheetOpenTop + sheetDy;

        return Material(
          type: MaterialType.transparency,
          child: Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _dismissSheet,
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: effectiveScrimAlpha),
                ),
              ),
              Padding(
                padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Transform.translate(
                    offset: Offset(0, sheetDy),
                    child: SizedBox(height: sheetHeight, child: child),
                  ),
                ),
              ),
              if (animating && beamOpacity > 0.02)
                IgnorePointer(
                  child: CustomPaint(
                    painter: _GeoLiftBeamPainter(
                      from: Offset(geoPos.dx, geoPos.dy + geoSize * 0.28),
                      to: Offset(handleX, liveSheetTop + 10),
                      color: condition.accent(palette),
                      opacity: beamOpacity,
                    ),
                  ),
                ),
              if (animating)
                Positioned(
                  left: geoPos.dx - geoSize / 2,
                  top: geoPos.dy - geoSize / 2,
                  width: geoSize,
                  height: geoSize,
                  child: IgnorePointer(
                    child: RepaintBoundary(
                      child: Transform.rotate(
                        angle: tilt,
                        child: Transform.scale(
                          scaleX: scaleX,
                          scaleY: scaleY,
                          child: GeoMascotAvatar(
                            condition: condition,
                            isSensorFault: isFault,
                            size: geoSize,
                            showFloatingShadow: false,
                            floatingScaleBlend: geoBlend,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _GeoLiftBeamPainter extends CustomPainter {
  const _GeoLiftBeamPainter({
    required this.from,
    required this.to,
    required this.color,
    required this.opacity,
  });

  final Offset from;
  final Offset to;
  final Color color;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final dy = to.dy - from.dy;
    if (dy <= 4) {
      return;
    }
    final beamRect = Rect.fromPoints(
      Offset(from.dx - 24, from.dy),
      Offset(to.dx + 24, to.dy),
    );
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.8
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          color.withValues(alpha: 0.72 * opacity),
          color.withValues(alpha: 0.24 * opacity),
        ],
      ).createShader(beamRect);
    for (final spread in [-15.0, 0.0, 15.0]) {
      final path = Path()
        ..moveTo(from.dx + spread * 0.28, from.dy)
        ..quadraticBezierTo(
          from.dx + spread,
          (from.dy + to.dy) / 2,
          to.dx + spread * 0.92,
          to.dy,
        );
      canvas.drawPath(path, glow);
    }
    final pad = Paint()
      ..style = PaintingStyle.fill
      ..color = color.withValues(alpha: 0.26 * opacity);
    canvas.drawOval(
      Rect.fromCenter(center: to, width: 56, height: 10),
      pad,
    );
  }

  @override
  bool shouldRepaint(_GeoLiftBeamPainter old) =>
      old.from != from ||
      old.to != to ||
      old.color != color ||
      old.opacity != opacity;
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
    this.headerGeoOpacityListenable,
    this.headerGeoKey,
    this.onClose,
    this.onActionSelected,
  });

  final AppUser user;
  final VoidCallback? onOpenAbout;

  /// Tampil sebagai isi sheet chat melayang: ada pegangan tarik dan tombol tutup.
  final bool isSheet;
  final ValueListenable<double>? headerGeoOpacityListenable;
  final GlobalKey? headerGeoKey;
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
    unawaited(
      ref
          .read(aiAgentControllerProvider.notifier)
          .sendMessage(text, user: widget.user),
    );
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
        top: !widget.isSheet,
        bottom: false,
        child: Column(
          children: [
            if (widget.isSheet)
              ColoredBox(
                color: palette.surface,
                child: Padding(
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
              ),
            _GeoConsoleHeader(
              condition: condition,
              telemetry: telemetry,
              includeLiveContext: aiState.includeLiveContext,
              isCloudConfigured: gateway.isCloudConfigured,
              headerGeoOpacityListenable: widget.headerGeoOpacityListenable,
              headerGeoKey: widget.headerGeoKey,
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
    this.headerGeoOpacityListenable,
    this.headerGeoKey,
    this.onClose,
  });

  final DashboardCondition condition;
  final RealtimeTelemetry? telemetry;
  final bool includeLiveContext;
  final bool isCloudConfigured;
  final ValueListenable<double>? headerGeoOpacityListenable;
  final GlobalKey? headerGeoKey;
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
                KeyedSubtree(
                  key: headerGeoKey,
                  child: headerGeoOpacityListenable == null
                      ? GeoMascotAvatar(
                          condition: condition,
                          isSensorFault: isSensorFault,
                          size: 38,
                        )
                      : ValueListenableBuilder<double>(
                          valueListenable: headerGeoOpacityListenable!,
                          builder: (context, opacity, child) {
                            if (opacity >= 0.999) {
                              return child!;
                            }
                            return Opacity(
                              opacity: opacity.clamp(0.0, 1.0),
                              child: child,
                            );
                          },
                          child: GeoMascotAvatar(
                            condition: condition,
                            isSensorFault: isSensorFault,
                            size: 38,
                          ),
                        ),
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
                  if (message.actions.length >= 2 &&
                      !message.actions.any((a) => a.isTour))
                    _GeoActionChip(
                      action: GeoAction.customTour(message.actions),
                      palette: palette,
                      onTap: onActionSelected == null
                          ? null
                          : () => onActionSelected!(
                              GeoAction.customTour(message.actions),
                            ),
                    ),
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
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 2),
          child: GeoMascotAvatar(
            condition: condition,
            isSensorFault: isSensorFault,
            size: 30,
          ),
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
