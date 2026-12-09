import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/motion/terra_motion.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import '../../../dashboard/domain/dashboard_condition.dart';
import '../../../dashboard/presentation/dashboard_style.dart';
import '../../../dashboard/providers/dashboard_providers.dart';
import '../../domain/geo_actions.dart';
import '../../domain/geo_motion_spec.dart';
import '../../providers/ai_agent_providers.dart';
import '../../providers/geo_companion_providers.dart';
import 'geo_mascot_avatar.dart';

/// Pusat Geo pada posisi tersimpan di dalam area aman seluas [area].
Offset geoDockCenter(
  Size area,
  GeoDockPlacement placement, {
  double topInset = 0,
}) {
  const size = GeoMotionSpec.dockSize;
  const margin = GeoMotionSpec.dockMargin;
  final hidden = placement.tucked ? size - GeoMotionSpec.tuckVisible : 0.0;
  final x = placement.dockRight
      ? area.width - margin - size / 2 + hidden
      : margin + size / 2 - hidden;
  final usable = math.max(0.0, area.height - topInset - size - margin * 2);
  final y = topInset + margin + placement.yFraction * usable + size / 2;
  return Offset(x, y);
}

/// Geo yang melayang di tepi layar: bernapas, condong saat diseret,
/// menempel halus ke tepi, tidur saat lama didiamkan, dan bisa dilipat.
class GeoFloatingDock extends ConsumerStatefulWidget {
  const GeoFloatingDock({
    super.key,
    required this.onOpenChat,
    this.hidden = false,
    this.topInset = 0,
  });

  /// Dipanggil saat Geo diketuk. Dock tidak tahu cara membuka sheet chat.
  final VoidCallback onOpenChat;
  final bool hidden;
  final double topInset;

  @override
  ConsumerState<GeoFloatingDock> createState() => _GeoFloatingDockState();
}

class _GeoFloatingDockState extends ConsumerState<GeoFloatingDock>
    with TickerProviderStateMixin {
  late final AnimationController _life;
  late final AnimationController _aura;
  late final AnimationController _snap;
  late final AnimationController _pop;

  Timer? _sleepTimer;
  GeoCompanionMood? _lastAuraMood;
  bool _breathedOnce = false;
  Offset? _dragCenter;
  Offset _snapFrom = Offset.zero;
  Offset _snapTo = Offset.zero;
  double _lean = 0;
  double _stretch = 0;
  DateTime? _lastMove;
  Size _area = Size.zero;

  @override
  void initState() {
    super.initState();
    _life = AnimationController(
      vsync: this,
      // Dua napas halus yang masuk dan keluar pelan, bukan putaran tanpa akhir,
      // supaya hemat baterai dan aman untuk pumpAndSettle.
      duration: const Duration(milliseconds: 5600),
    );
    _aura = AnimationController(
      vsync: this,
      duration: GeoMotionSpec.auraLap * 2,
    );
    _snap = AnimationController(vsync: this, duration: GeoMotionSpec.snapDuration)
      ..addListener(_onSnapTick)
      ..addStatusListener(_onSnapStatus);
    _pop = AnimationController(vsync: this, duration: GeoMotionSpec.popDuration);
    _armSleepTimer();
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _life.dispose();
    _aura.dispose();
    _snap.dispose();
    _pop.dispose();
    super.dispose();
  }

  bool get _animationsAllowed =>
      !MediaQuery.disableAnimationsOf(context) &&
      TickerMode.valuesOf(context).enabled;

  void _armSleepTimer() {
    _sleepTimer?.cancel();
    _sleepTimer = Timer(GeoMotionSpec.autoSleepAfter, () {
      if (!mounted) {
        return;
      }
      final controller = ref.read(geoCompanionControllerProvider.notifier);
      if (ref.read(geoCompanionControllerProvider).mood ==
          GeoCompanionMood.idle) {
        controller.setMood(GeoCompanionMood.sleeping);
      }
    });
  }

  void _wake() {
    final controller = ref.read(geoCompanionControllerProvider.notifier);
    if (ref.read(geoCompanionControllerProvider).mood ==
        GeoCompanionMood.sleeping) {
      controller.setMood(GeoCompanionMood.idle);
    }
    _armSleepTimer();
    _breathe();
  }

  void _breathe() {
    if (_animationsAllowed && !widget.hidden && !_life.isAnimating) {
      _life.forward(from: 0);
    }
  }

  void _syncLoops(GeoCompanionMood mood) {
    final allowed = _animationsAllowed && !widget.hidden;
    if (!allowed) {
      if (_life.isAnimating) {
        _life.stop();
      }
      if (_aura.isAnimating) {
        _aura.stop();
      }
      return;
    }
    if (!_breathedOnce) {
      _breathedOnce = true;
      _life.forward(from: 0);
    }
    final needsAura = mood == GeoCompanionMood.thinking ||
        mood == GeoCompanionMood.guiding ||
        mood == GeoCompanionMood.alert;
    if (needsAura && _lastAuraMood != mood) {
      _aura.forward(from: 0);
    }
    _lastAuraMood = needsAura ? mood : null;
  }

  void _onSnapTick() {
    if (!mounted) {
      return;
    }
    final t = Curves.easeOutCubic.transform(_snap.value);
    setState(() {
      _dragCenter = Offset.lerp(_snapFrom, _snapTo, t);
      _lean *= 1 - t * 0.6;
      _stretch *= 1 - t * 0.6;
    });
  }

  void _onSnapStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() {
        _dragCenter = null;
        _lean = 0;
        _stretch = 0;
      });
      _breathe();
    }
  }

  void _onPanStart(DragStartDetails details, Offset center) {
    _wake();
    _snap.stop();
    final controller = ref.read(geoCompanionControllerProvider.notifier);
    controller.setMenuOpen(false);
    if (ref.read(geoCompanionControllerProvider).placement.tucked) {
      controller.setTucked(false);
    }
    setState(() {
      _dragCenter = center;
      _lastMove = DateTime.now();
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final current = _dragCenter;
    if (current == null || _area.isEmpty) {
      return;
    }
    final now = DateTime.now();
    final dt = math.max(
      0.008,
      (_lastMove == null ? 0.016 : now.difference(_lastMove!).inMicroseconds / 1e6),
    );
    _lastMove = now;
    final speedX = details.delta.dx / dt;
    final speed = details.delta.distance / dt;
    final half = GeoMotionSpec.dockSize / 2;
    final next = Offset(
      (current.dx + details.delta.dx).clamp(-half, _area.width + half),
      (current.dy + details.delta.dy).clamp(
        widget.topInset + half,
        _area.height - half,
      ),
    );
    setState(() {
      _dragCenter = next;
      _lean = (speedX * GeoMotionSpec.leanPerSpeed).clamp(
        -GeoMotionSpec.leanMax,
        GeoMotionSpec.leanMax,
      );
      _stretch = (speed / 9000).clamp(0.0, GeoMotionSpec.stretchMax);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    final center = _dragCenter;
    if (center == null || _area.isEmpty) {
      return;
    }
    final dockRight = center.dx >= _area.width / 2;
    final usable = math.max(
      1.0,
      _area.height -
          widget.topInset -
          GeoMotionSpec.dockSize -
          GeoMotionSpec.dockMargin * 2,
    );
    final yFraction =
        ((center.dy - GeoMotionSpec.dockSize / 2 - widget.topInset - GeoMotionSpec.dockMargin) /
                usable)
            .clamp(0.0, 1.0);
    final controller = ref.read(geoCompanionControllerProvider.notifier);
    final beyondEdge = center.dx < 0 || center.dx > _area.width;
    controller.moveDock(dockRight: dockRight, yFraction: yFraction);
    if (beyondEdge) {
      controller.setTucked(true);
    }
    final target = geoDockCenter(
      _area,
      ref.read(geoCompanionControllerProvider).placement,
      topInset: widget.topInset,
    );
    if (MediaQuery.disableAnimationsOf(context)) {
      setState(() {
        _dragCenter = null;
        _lean = 0;
        _stretch = 0;
      });
      return;
    }
    _snapFrom = center;
    _snapTo = target;
    _snap.forward(from: 0);
  }

  void _onTap() {
    _wake();
    final controller = ref.read(geoCompanionControllerProvider.notifier);
    final state = ref.read(geoCompanionControllerProvider);
    if (state.isMenuOpen) {
      controller.setMenuOpen(false);
      return;
    }
    if (state.placement.tucked) {
      controller.setTucked(false);
      return;
    }
    if (_animationsAllowed) {
      _pop.forward(from: 0);
    }
    widget.onOpenChat();
  }

  void _onLongPress() {
    _wake();
    ref
        .read(geoCompanionControllerProvider.notifier)
        .setMenuOpen(!ref.read(geoCompanionControllerProvider).isMenuOpen);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.hidden) {
      _sleepTimer?.cancel();
      if (_life.isAnimating) {
        _life.stop();
      }
      if (_aura.isAnimating) {
        _aura.stop();
      }
      return const SizedBox.shrink();
    }

    final palette = TerraPalette.of(context);
    final companion = ref.watch(geoCompanionControllerProvider);
    final (condition, isFault) = ref.watch(
      dashboardViewModelProvider.select(
        (s) => (s.condition, s.telemetry?.isSensorFault ?? false),
      ),
    );

    ref.listen<DashboardCondition>(
      dashboardViewModelProvider.select((s) => s.condition),
      (previous, next) {
        if (previous != next) {
          _wake();
        }
      },
    );

    final alertCondition = condition == DashboardCondition.bahaya ||
        condition == DashboardCondition.waspada;
    final mood = (companion.mood == GeoCompanionMood.idle ||
            companion.mood == GeoCompanionMood.sleeping) &&
            alertCondition
        ? GeoCompanionMood.alert
        : companion.mood;
    _syncLoops(mood);

    return LayoutBuilder(
      builder: (context, constraints) {
        _area = Size(constraints.maxWidth, constraints.maxHeight);
        final resting = geoDockCenter(
          _area,
          companion.placement,
          topInset: widget.topInset,
        );
        final center = _dragCenter ?? resting;
        const size = GeoMotionSpec.dockSize;
        final sleeping = mood == GeoCompanionMood.sleeping;
        final auraColor = switch (mood) {
          GeoCompanionMood.alert => condition.accent(palette),
          GeoCompanionMood.sleeping => palette.textMuted,
          _ => palette.accent,
        };

        final avatar = AnimatedBuilder(
          animation: Listenable.merge([_life, _pop, _aura]),
          builder: (context, child) {
            final reduce = MediaQuery.disableAnimationsOf(context);
            final amp = sleeping
                ? GeoMotionSpec.sleepHoverAmplitude
                : GeoMotionSpec.hoverAmplitude;
            final hover = reduce
                ? 0.0
                : math.sin(_life.value * math.pi * 4) *
                    math.sin(_life.value * math.pi) *
                    amp;
            final popScale = reduce || !_pop.isAnimating
                ? 1.0
                : 1 + 0.14 * math.sin(_pop.value * math.pi);
            final restScale = sleeping ? 0.92 : 1.0;
            final stretchX = 1 - _stretch * 0.5;
            final stretchY = 1 + _stretch;
            return Transform.translate(
              offset: Offset(0, hover),
              child: Transform.rotate(
                angle: _lean,
                child: Transform.scale(
                  scaleX: restScale * popScale * stretchX,
                  scaleY: restScale * popScale * stretchY,
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      if (_aura.isAnimating ||
                          mood == GeoCompanionMood.alert ||
                          mood == GeoCompanionMood.thinking)
                        IgnorePointer(
                          child: CustomPaint(
                            size: const Size.square(size + 14),
                            painter: GeoAuraPainter(
                              progress: _aura.value,
                              color: auraColor,
                              animated: !reduce,
                            ),
                          ),
                        ),
                      child!,
                    ],
                  ),
                ),
              ),
            );
          },
          child: GeoMascotAvatar(
            condition: condition,
            isSensorFault: isFault,
            size: size,
          ),
        );

        final dockRight = companion.placement.dockRight;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (companion.isMenuOpen)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => ref
                      .read(geoCompanionControllerProvider.notifier)
                      .setMenuOpen(false),
                ),
              ),
            if (companion.whisperText != null && !companion.isMenuOpen)
              Positioned(
                top: center.dy - 18,
                left: dockRight ? null : center.dx + size / 2 + 8,
                right: dockRight ? _area.width - (center.dx - size / 2) + 8 : null,
                child: GeoWhisperPill(text: companion.whisperText!),
              ),
            if (companion.isMenuOpen)
              Positioned(
                top: (center.dy - 4 * 48 / 2).clamp(
                  widget.topInset + 8,
                  math.max(widget.topInset + 8, _area.height - 4 * 48 - 16),
                ),
                left: dockRight ? null : center.dx + size / 2 + 8,
                right: dockRight ? _area.width - (center.dx - size / 2) + 8 : null,
                child: GeoQuickMenu(
                  onForecast: _askForecast,
                  onTour: () => ref
                      .read(geoCompanionControllerProvider.notifier)
                      .startGuide(terraQuickTourSteps),
                  onAlarmCheck: () => ref
                      .read(geoCompanionControllerProvider.notifier)
                      .startGuide([
                        GeoAction.forTarget(GeoTargetId.aboutBackgroundMonitor),
                      ]),
                  onTuck: () {
                    final controller = ref.read(
                      geoCompanionControllerProvider.notifier,
                    );
                    controller.setMenuOpen(false);
                    controller.setTucked(true);
                  },
                ),
              ),
            Positioned(
              left: center.dx - size / 2,
              top: center.dy - size / 2,
              width: size,
              height: size,
              child: RepaintBoundary(
                child: Semantics(
                  button: true,
                  label: 'Geo, asisten TERRA. Ketuk untuk bertanya, tekan lama untuk menu.',
                  onLongPress: _onLongPress,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _onTap,
                    onLongPress: _onLongPress,
                    onPanStart: (d) => _onPanStart(d, center),
                    onPanUpdate: _onPanUpdate,
                    onPanEnd: _onPanEnd,
                    child: avatar,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  void _askForecast() {
    final controller = ref.read(geoCompanionControllerProvider.notifier);
    controller.setMenuOpen(false);
    unawaited(
      ref
          .read(aiAgentControllerProvider.notifier)
          .sendMessage('Perkiraan kondisi lereng hari ini'),
    );
    widget.onOpenChat();
  }
}

/// Cincin cahaya yang berlari satu putaran mengitari Geo saat berpikir,
/// memandu, atau memberi peringatan.
class GeoAuraPainter extends CustomPainter {
  const GeoAuraPainter({
    required this.progress,
    required this.color,
    required this.animated,
  });

  final double progress;
  final Color color;
  final bool animated;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = color.withValues(alpha: 0.22);
    canvas.drawCircle(center, radius, base);

    final start = animated ? progress * math.pi * 4 : -math.pi / 2;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.6
      ..color = color.withValues(alpha: 0.9);
    canvas.drawArc(rect, start, math.pi * 0.55, false, arc);
  }

  @override
  bool shouldRepaint(GeoAuraPainter old) =>
      old.progress != progress || old.color != color || old.animated != animated;
}

/// Pil bisikan kecil di samping Geo untuk tugas singkat, hilang sendiri.
class GeoWhisperPill extends StatelessWidget {
  const GeoWhisperPill({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    return IgnorePointer(
      child: TerraFadeSlideIn(
        offsetY: 4,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 190),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: palette.line),
              boxShadow: [
                BoxShadow(
                  color: palette.dashboard.cardShadow,
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TerraTypography.caption(palette.textPrimary, size: 12),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Menu singkat yang muncul saat Geo ditekan lama.
class GeoQuickMenu extends StatelessWidget {
  const GeoQuickMenu({
    super.key,
    required this.onForecast,
    required this.onTour,
    required this.onAlarmCheck,
    required this.onTuck,
  });

  final VoidCallback onForecast;
  final VoidCallback onTour;
  final VoidCallback onAlarmCheck;
  final VoidCallback onTuck;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    return TerraFadeSlideIn(
      offsetY: 6,
      child: Material(
        color: palette.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: palette.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 190, maxWidth: 230),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _MenuRow(
                icon: Icons.thunderstorm_outlined,
                label: 'Perkiraan Hari Ini',
                onTap: onForecast,
              ),
              _MenuRow(
                icon: Icons.route_rounded,
                label: 'Tur Cepat 4 Langkah',
                onTap: onTour,
              ),
              _MenuRow(
                icon: Icons.notifications_active_outlined,
                label: 'Cek Izin Alarm',
                onTap: onAlarmCheck,
              ),
              _MenuRow(
                icon: Icons.keyboard_double_arrow_right_rounded,
                label: 'Lipat ke Tepi',
                onTap: onTuck,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              Icon(icon, size: 18, color: palette.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TerraTypography.body(palette.textPrimary, size: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
