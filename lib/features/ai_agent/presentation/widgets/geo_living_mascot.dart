import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import '../../../dashboard/domain/dashboard_condition.dart';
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
  late final AnimationController _snap;
  late final AnimationController _pop;
  late final AnimationController _visibility;

  Timer? _sleepTimer;
  bool _breathedOnce = false;
  bool _wasHandoffHidden = false;
  Offset? _dragCenter;
  Offset _snapFrom = Offset.zero;
  Offset _snapTo = Offset.zero;
  double _snapLeanFrom = 0;
  double _snapStretchFrom = 0;
  double _lean = 0;
  double _stretch = 0;
  DateTime? _lastMove;
  Size _area = Size.zero;

  bool get _isFlutterTest => Platform.environment.containsKey('FLUTTER_TEST');

  @override
  void initState() {
    super.initState();
    _life = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _isFlutterTest ? 5600 : 2600),
    );
    _snap = AnimationController(vsync: this, duration: GeoMotionSpec.snapDuration)
      ..addListener(_onSnapTick)
      ..addStatusListener(_onSnapStatus);
    _pop = AnimationController(vsync: this, duration: GeoMotionSpec.popDuration);
    _visibility = AnimationController(
      vsync: this,
      duration: GeoMotionSpec.menuInDuration,
      reverseDuration: GeoMotionSpec.menuOutDuration,
      value: widget.hidden ? 0.0 : 1.0,
    )..addStatusListener(_onVisibilityStatus);
    _armSleepTimer();
  }

  @override
  void didUpdateWidget(covariant GeoFloatingDock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hidden == oldWidget.hidden) {
      return;
    }
    final companion = ref.read(geoCompanionControllerProvider);
    final handoff = companion.isChatOpen || companion.guide != null;
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (widget.hidden) {
      _wasHandoffHidden = handoff;
      _sleepTimer?.cancel();
      if (_life.isAnimating) {
        _life.stop();
      }
      if (handoff || reduce) {
        _visibility.value = 0.0;
      } else {
        _visibility.reverse();
      }
    } else {
      final immediateReturn = _wasHandoffHidden || reduce;
      _wasHandoffHidden = false;
      _armSleepTimer();
      _breathe();
      if (immediateReturn) {
        _visibility.value = 1.0;
        if (!reduce && _animationsAllowed) {
          _pop.forward(from: 0.0);
        }
      } else {
        _visibility.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _life.dispose();
    _snap.dispose();
    _pop.dispose();
    _visibility.dispose();
    super.dispose();
  }

  void _onVisibilityStatus(AnimationStatus status) {
    if ((status == AnimationStatus.dismissed ||
            status == AnimationStatus.completed) &&
        mounted) {
      setState(() {});
    }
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
    if (!_animationsAllowed || widget.hidden) {
      return;
    }
    if (_isFlutterTest) {
      if (!_life.isAnimating) {
        _life.forward(from: 0);
      }
    } else if (!_life.isAnimating) {
      _life.repeat();
    }
  }

  void _syncLoops() {
    final allowed = _animationsAllowed && !widget.hidden;
    if (!allowed) {
      if (_life.isAnimating) {
        _life.stop();
      }
      return;
    }
    if (_isFlutterTest) {
      if (!_breathedOnce) {
        _breathedOnce = true;
        _life.forward(from: 0);
      }
    } else if (!_life.isAnimating) {
      _life.repeat();
    }
  }

  void _onSnapTick() {
    if (!mounted) {
      return;
    }
    final t = Curves.easeOutCubic.transform(_snap.value);
    setState(() {
      _dragCenter = Offset.lerp(_snapFrom, _snapTo, t);
      _lean = _snapLeanFrom * (1.0 - t);
      _stretch = _snapStretchFrom * (1.0 - t);
    });
  }

  void _onSnapStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && mounted) {
      setState(() {
        _dragCenter = null;
        _lean = 0;
        _stretch = 0;
        _snapLeanFrom = 0;
        _snapStretchFrom = 0;
      });
      if (_animationsAllowed) {
        _pop.forward(from: 0.0);
      }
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
    final drop = GeoMotionSpec.resolveDragDrop(
      center: center,
      velocity: details.velocity.pixelsPerSecond,
      area: _area,
    );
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
    controller.moveDock(dockRight: drop.dockRight, yFraction: yFraction);
    if (drop.tucked) {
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
        _snapLeanFrom = 0;
        _snapStretchFrom = 0;
      });
      return;
    }
    _snapFrom = center;
    _snapTo = target;
    _snapLeanFrom = _lean;
    _snapStretchFrom = _stretch;
    _snap.duration = GeoMotionSpec.snapDuration;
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
      if (_animationsAllowed) {
        _pop.forward(from: 0);
      }
      return;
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
    if (widget.hidden && !_visibility.isAnimating && _visibility.value == 0.0) {
      _sleepTimer?.cancel();
      if (_life.isAnimating) {
        _life.stop();
      }
      return const SizedBox.shrink();
    }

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

    ref.listen<GeoDockPlacement>(
      geoCompanionControllerProvider.select((s) => s.placement),
      (previous, next) {
        if (previous == null ||
            previous == next ||
            _dragCenter != null ||
            _area.isEmpty ||
            MediaQuery.disableAnimationsOf(context)) {
          return;
        }
        final from = geoDockCenter(_area, previous, topInset: widget.topInset);
        final to = geoDockCenter(_area, next, topInset: widget.topInset);
        if ((from - to).distance <= 0.5) {
          return;
        }
        _snapFrom = from;
        _snapTo = to;
        _snapLeanFrom = _lean;
        _snapStretchFrom = _stretch;
        _snap.duration = GeoMotionSpec.tuckDuration;
        _snap.forward(from: 0);
      },
    );

    final alertCondition = condition == DashboardCondition.bahaya ||
        condition == DashboardCondition.waspada;
    final mood = (companion.mood == GeoCompanionMood.idle ||
            companion.mood == GeoCompanionMood.sleeping) &&
            alertCondition
        ? GeoCompanionMood.alert
        : companion.mood;
    _syncLoops();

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
        final dockRight = companion.placement.dockRight;
        final reduceMotion = MediaQuery.disableAnimationsOf(context);

        final avatar = AnimatedBuilder(
          animation: Listenable.merge([_life, _pop, _visibility]),
          builder: (context, _) {
            final reduce = MediaQuery.disableAnimationsOf(context);
            final amp = sleeping
                ? GeoMotionSpec.sleepHoverAmplitude
                : GeoMotionSpec.hoverAmplitude;
            var wave = 0.0;
            var sway = 0.0;
            var breathe = 1.0;
            if (!reduce) {
              if (_isFlutterTest) {
                wave = math.sin(_life.value * math.pi * 4) *
                    math.sin(_life.value * math.pi);
              } else {
                wave = math.sin(_life.value * math.pi * 2) * 0.55;
                sway = math.sin(_life.value * math.pi * 2 + 0.7) *
                    (sleeping ? 0.012 : 0.022);
                breathe = 1 + math.sin(_life.value * math.pi * 4) * 0.012;
              }
            }
            final hover = wave * amp;
            final settle = reduce || !_pop.isAnimating
                ? (scaleX: 1.0, scaleY: 1.0)
                : GeoMotionSpec.landingSettle(_pop.value);
            final visT = reduce
                ? (widget.hidden ? 0.0 : 1.0)
                : Curves.easeOutBack
                    .transform(_visibility.value.clamp(0.0, 1.0))
                    .clamp(0.0, 1.15);
            final restScale = (sleeping ? 0.90 : 1.0) * breathe * visT;
            final stretchX = 1 - _stretch * 0.5;
            final stretchY = 1 + _stretch;
            final peekTilt = companion.placement.tucked && _dragCenter == null
                ? (dockRight ? -0.14 : 0.14)
                : (sleeping && _dragCenter == null
                      ? (dockRight ? 0.05 : -0.05)
                      : 0.0);

            final mascot = Transform.translate(
              offset: Offset(0, hover),
              child: Transform.rotate(
                angle: _lean + sway + peekTilt,
                child: Transform.scale(
                  scaleX: restScale * settle.scaleX * stretchX,
                  scaleY: restScale * settle.scaleY * stretchY,
                  child: GeoMascotAvatar(
                    condition: condition,
                    isSensorFault: isFault,
                    size: size,
                    showFloatingShadow: true,
                    hoverFraction: wave,
                  ),
                ),
              ),
            );
            if (reduce || _visibility.value >= 0.999) {
              return mascot;
            }
            return FadeTransition(opacity: _visibility, child: mascot);
          },
        );

        final switcherIn = reduceMotion
            ? Duration.zero
            : GeoMotionSpec.menuInDuration;
        final switcherOut = reduceMotion
            ? Duration.zero
            : GeoMotionSpec.menuOutDuration;
        final anchor = dockRight ? Alignment.centerRight : Alignment.centerLeft;
        final showWhisper =
            !widget.hidden && companion.whisperText != null && !companion.isMenuOpen;
        final showMenu = !widget.hidden && companion.isMenuOpen;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            if (showMenu)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () => ref
                      .read(geoCompanionControllerProvider.notifier)
                      .setMenuOpen(false),
                ),
              ),
            Positioned(
              top: center.dy - 18,
              left: dockRight ? null : center.dx + size / 2 + 8,
              right: dockRight ? _area.width - (center.dx - size / 2) + 8 : null,
              child: AnimatedSwitcher(
                duration: switcherIn,
                reverseDuration: switcherOut,
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.86, end: 1.0).animate(anim),
                    alignment: anchor,
                    child: child,
                  ),
                ),
                child: showWhisper
                    ? KeyedSubtree(
                        key: ValueKey<String>('whisper-${companion.whisperText}'),
                        child: GeoWhisperPill(text: companion.whisperText!),
                      )
                    : const SizedBox.shrink(key: ValueKey<String>('whisper-empty')),
              ),
            ),
            Positioned(
              top: (center.dy - 4 * 48 / 2).clamp(
                widget.topInset + 8,
                math.max(widget.topInset + 8, _area.height - 4 * 48 - 16),
              ),
              left: dockRight ? null : center.dx + size / 2 + 8,
              right: dockRight ? _area.width - (center.dx - size / 2) + 8 : null,
              child: AnimatedSwitcher(
                duration: switcherIn,
                reverseDuration: switcherOut,
                switchInCurve: Curves.easeOutBack,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.86, end: 1.0).animate(anim),
                    alignment: anchor,
                    child: child,
                  ),
                ),
                child: showMenu
                    ? KeyedSubtree(
                        key: const ValueKey<String>('quick-menu'),
                        child: GeoQuickMenu(
                          dockRight: dockRight,
                          onForecast: _askForecast,
                          onTour: () => ref
                              .read(geoCompanionControllerProvider.notifier)
                              .startGuide(terraQuickTourSteps),
                          onAlarmCheck: () => ref
                              .read(geoCompanionControllerProvider.notifier)
                              .startGuide([
                                GeoAction.forTarget(
                                  GeoTargetId.aboutBackgroundMonitor,
                                ),
                              ]),
                          onTuck: () {
                            final controller = ref.read(
                              geoCompanionControllerProvider.notifier,
                            );
                            controller.setMenuOpen(false);
                            controller.setTucked(true);
                          },
                        ),
                      )
                    : const SizedBox.shrink(key: ValueKey<String>('menu-empty')),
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
                  label:
                      'Geo, asisten TERRA. Ketuk untuk bertanya, tekan lama untuk menu.',
                  onLongPress: widget.hidden ? null : _onLongPress,
                  child: GestureDetector(
                    behavior: widget.hidden
                        ? HitTestBehavior.deferToChild
                        : HitTestBehavior.opaque,
                    onTap: widget.hidden ? null : _onTap,
                    onLongPress: widget.hidden ? null : _onLongPress,
                    onPanStart: widget.hidden ? null : (d) => _onPanStart(d, center),
                    onPanUpdate: widget.hidden ? null : _onPanUpdate,
                    onPanEnd: widget.hidden ? null : _onPanEnd,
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

/// Pil bisikan kecil di samping Geo untuk tugas singkat, hilang sendiri.
class GeoWhisperPill extends StatelessWidget {
  const GeoWhisperPill({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    return IgnorePointer(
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
    );
  }
}

/// Menu singkat yang muncul saat Geo ditekan lama.
class GeoQuickMenu extends StatelessWidget {
  const GeoQuickMenu({
    super.key,
    this.dockRight = true,
    required this.onForecast,
    required this.onTour,
    required this.onAlarmCheck,
    required this.onTuck,
  });

  final bool dockRight;
  final VoidCallback onForecast;
  final VoidCallback onTour;
  final VoidCallback onAlarmCheck;
  final VoidCallback onTuck;

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    return Material(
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
              icon: dockRight
                  ? Icons.keyboard_double_arrow_right_rounded
                  : Icons.keyboard_double_arrow_left_rounded,
              label: 'Lipat ke Tepi',
              onTap: onTuck,
            ),
          ],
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
