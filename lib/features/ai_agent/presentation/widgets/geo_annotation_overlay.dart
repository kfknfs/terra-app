import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/motion/terra_motion.dart';
import '../../../../core/theme/terra_palette.dart';
import '../../../../core/theme/terra_typography.dart';
import '../../../dashboard/providers/dashboard_providers.dart';
import '../../domain/geo_actions.dart';
import '../../domain/geo_motion_spec.dart';
import '../../providers/geo_companion_providers.dart';
import 'geo_living_mascot.dart';
import 'geo_mascot_avatar.dart';

const double _geoPerchSize = 48;

/// Lapisan pemandu: Geo terbang melengkung ke samping elemen target, lalu
/// menggambar coretan tangan (kotak, lingkaran, garis bawah, panah) tanpa
/// menggelapkan layar, ditemani kartu penjelasan singkat.
class GeoAnnotationOverlay extends ConsumerStatefulWidget {
  const GeoAnnotationOverlay({
    super.key,
    required this.onAskGeo,
    this.topInset = 0,
  });

  /// Dipanggil saat pengguna memilih Tanya Geo pada kartu penjelasan.
  final VoidCallback onAskGeo;
  final double topInset;

  @override
  ConsumerState<GeoAnnotationOverlay> createState() =>
      _GeoAnnotationOverlayState();
}

class _GeoAnnotationOverlayState extends ConsumerState<GeoAnnotationOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _flight;
  late final AnimationController _marks;

  int _token = 0;
  Size _area = Size.zero;
  Rect? _target;
  Offset? _from;
  Offset? _perch;
  bool _calloutVisible = false;
  Offset? _lastPerch;
  final Set<Timer> _timers = <Timer>{};

  @override
  void initState() {
    super.initState();
    _flight = AnimationController(vsync: this, duration: GeoMotionSpec.flightDuration);
    _marks = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      final initial = ref.read(geoCompanionControllerProvider).guide;
      if (initial != null) {
        unawaited(_runStep(initial));
      }
    });
  }

  @override
  void dispose() {
    _token++;
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
    _flight.dispose();
    _marks.dispose();
    super.dispose();
  }

  /// Jeda yang ikut dibatalkan saat widget dibuang, tanpa timer menggantung.
  Future<void> _pause(Duration duration) {
    final completer = Completer<void>();
    late final Timer timer;
    timer = Timer(duration, () {
      _timers.remove(timer);
      completer.complete();
    });
    _timers.add(timer);
    return completer.future;
  }

  void _reset() {
    _token++;
    _flight.stop();
    _marks.stop();
    _target = null;
    _perch = null;
    _from = null;
    _lastPerch = null;
    _calloutVisible = false;
  }

  Future<void> _waitUntil(bool Function() ready, {int tries = 24}) async {
    for (var i = 0; i < tries && mounted; i++) {
      if (ready()) {
        return;
      }
      await _pause(const Duration(milliseconds: 50));
    }
  }

  Rect? _measure(GlobalKey key) {
    final ctx = key.currentContext;
    final overlayBox = context.findRenderObject();
    if (ctx == null || overlayBox is! RenderBox || !overlayBox.attached) {
      return null;
    }
    final box = ctx.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) {
      return null;
    }
    return box.localToGlobal(Offset.zero, ancestor: overlayBox) & box.size;
  }

  Future<void> _runStep(GeoGuideSession session) async {
    final token = ++_token;
    final reduce = MediaQuery.disableAnimationsOf(context);
    final registry = ref.read(geoSpotlightRegistryProvider);
    final action = session.current;
    final key = registry[action.target]!;

    setState(() {
      _calloutVisible = false;
      _target = null;
    });
    _marks.stop();

    // Beri waktu pergantian tab selesai sebelum mengukur posisi target.
    await _pause(
      reduce ? const Duration(milliseconds: 16) : const Duration(milliseconds: 220),
    );
    if (!mounted || token != _token) {
      return;
    }
    await _waitUntil(() {
      final ctx = key.currentContext;
      final box = ctx?.findRenderObject();
      return box is RenderBox && box.attached && box.hasSize;
    });
    if (!mounted || token != _token) {
      return;
    }

    final ctx = key.currentContext;
    if (ctx != null && ctx.mounted) {
      try {
        await Scrollable.ensureVisible(
          ctx,
          alignment: 0.35,
          duration: reduce ? Duration.zero : const Duration(milliseconds: 280),
          curve: TerraMotion.curveOut,
        );
      } on Object {
        // Target tanpa Scrollable: posisinya sudah benar.
      }
    }
    if (!mounted || token != _token) {
      return;
    }

    final rect = _measure(key);
    final area = _area;
    final dock = geoDockCenter(
      area,
      ref.read(geoCompanionControllerProvider).placement,
      topInset: widget.topInset,
    );
    final perch = rect == null
        ? Offset(area.width / 2, widget.topInset + 40)
        : _choosePerch(rect, area);

    setState(() {
      _target = rect;
      _from = _lastPerch ?? dock;
      _perch = perch;
    });

    _flight.duration = reduce ? Duration.zero : GeoMotionSpec.flightDuration;
    try {
      await _flight.forward(from: 0).orCancel;
    } on TickerCanceled {
      return;
    }
    if (!mounted || token != _token) {
      return;
    }
    _lastPerch = perch;

    final mainDraw = switch (action.markShape) {
      GeoMarkShape.box => GeoMotionSpec.boxDraw,
      GeoMarkShape.circle => GeoMotionSpec.circleDraw,
      GeoMarkShape.underline => GeoMotionSpec.underlineDraw,
      GeoMarkShape.arrow => GeoMotionSpec.arrowDraw,
    };
    setState(() => _calloutVisible = true);
    if (rect != null) {
      if (reduce) {
        _marks.value = 1;
      } else {
        _marks.duration = mainDraw + GeoMotionSpec.arrowDraw;
        unawaited(_marks.forward(from: 0).orCancel.catchError((_) {}));
      }
    }
  }

  /// Tempat Geo hinggap di samping target tanpa menutupinya.
  Offset _choosePerch(Rect target, Size area) {
    const half = _geoPerchSize / 2;
    const gap = 16.0;
    final top = widget.topInset + 8;
    final candidates = <Offset>[
      Offset(target.left - gap - half, target.center.dy),
      Offset(target.right + gap + half, target.center.dy),
      Offset(target.left + half, target.top - gap - half),
      Offset(target.left + half, target.bottom + gap + half),
    ];
    for (final c in candidates) {
      final box = Rect.fromCenter(center: c, width: _geoPerchSize, height: _geoPerchSize);
      final inside = box.left >= 8 &&
          box.right <= area.width - 8 &&
          box.top >= top &&
          box.bottom <= area.height - 8;
      if (inside && !box.overlaps(target)) {
        return c;
      }
    }
    return Offset(
      (target.left + half).clamp(half + 8, math.max(half + 8, area.width - half - 8)),
      (target.top - half - 4).clamp(top + half, math.max(top + half, area.height - half - 8)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final guide = ref.watch(
      geoCompanionControllerProvider.select((s) => s.guide),
    );

    ref.listen<GeoGuideSession?>(
      geoCompanionControllerProvider.select((s) => s.guide),
      (previous, next) {
        if (next == null) {
          setState(_reset);
          return;
        }
        final changed = previous == null ||
            previous.index != next.index ||
            !identical(previous.steps, next.steps);
        if (changed) {
          if (previous == null || !identical(previous.steps, next.steps)) {
            _lastPerch = null;
          }
          unawaited(_runStep(next));
        }
      },
    );

    if (guide == null) {
      return const SizedBox.shrink();
    }

    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;
    final inkColor = isDark ? const Color(0xFF080D1A) : const Color(0xFFFFFFFF);
    final coreColor = isDark ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8);
    final condition = ref.watch(
      dashboardViewModelProvider.select((s) => s.condition),
    );
    final isFault = ref.watch(
      dashboardViewModelProvider.select((s) => s.telemetry?.isSensorFault ?? false),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        _area = Size(constraints.maxWidth, constraints.maxHeight);
        final target = _target;
        final perch = _perch;
        final action = guide.current;

        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => ref
                    .read(geoCompanionControllerProvider.notifier)
                    .dismissGuide(),
              ),
            ),
            if (target != null && perch != null)
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: _marks,
                      builder: (context, _) {
                        final mainDraw = switch (action.markShape) {
                          GeoMarkShape.box => GeoMotionSpec.boxDraw,
                          GeoMarkShape.circle => GeoMotionSpec.circleDraw,
                          GeoMarkShape.underline => GeoMotionSpec.underlineDraw,
                          GeoMarkShape.arrow => GeoMotionSpec.arrowDraw,
                        };
                        final totalMs =
                            (mainDraw + GeoMotionSpec.arrowDraw).inMilliseconds;
                        final elapsed = _marks.value * totalMs;
                        final primary = (elapsed / mainDraw.inMilliseconds).clamp(0.0, 1.0);
                        final arrow = ((elapsed - mainDraw.inMilliseconds * 0.6) /
                                GeoMotionSpec.arrowDraw.inMilliseconds)
                            .clamp(0.0, 1.0);
                        return CustomPaint(
                          painter: GeoMarksPainter(
                            shape: action.markShape,
                            target: target,
                            geo: Rect.fromCenter(
                              center: perch,
                              width: _geoPerchSize,
                              height: _geoPerchSize,
                            ),
                            seed: action.target.index * 131 + 97,
                            primaryProgress: primary,
                            arrowProgress: arrow,
                            inkColor: inkColor,
                            coreColor: coreColor,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            if (perch != null && _from != null)
              AnimatedBuilder(
                animation: _flight,
                builder: (context, child) {
                  final t = TerraMotion.curveOut.transform(_flight.value);
                  final pos = GeoMarkGeometry.flightPoint(_from!, perch, t);
                  return Positioned(
                    left: pos.dx - _geoPerchSize / 2,
                    top: pos.dy - _geoPerchSize / 2,
                    width: _geoPerchSize,
                    height: _geoPerchSize,
                    child: child!,
                  );
                },
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: GeoMascotAvatar(
                      condition: condition,
                      isSensorFault: isFault,
                      size: _geoPerchSize,
                    ),
                  ),
                ),
              ),
            if (_calloutVisible)
              _buildCallout(context, guide, target, perch, palette),
          ],
        );
      },
    );
  }

  Widget _buildCallout(
    BuildContext context,
    GeoGuideSession guide,
    Rect? target,
    Offset? perch,
    TerraPalette palette,
  ) {
    final action = guide.current;
    final area = _area;
    final topLimit = widget.topInset + 12;

    double? top;
    double? bottom;
    if (target == null) {
      top = topLimit + 56;
    } else {
      final spaceBelow = area.height - target.bottom;
      final spaceAbove = target.top - topLimit;
      if (spaceBelow >= 190 || spaceBelow >= spaceAbove) {
        var desiredTop = target.bottom + 20;
        if (perch != null && perch.dy > target.bottom) {
          desiredTop = math.max(desiredTop, perch.dy + _geoPerchSize / 2 + 12);
        }
        if (desiredTop > area.height - 260) {
          bottom = 12;
        } else {
          top = desiredTop;
        }
      } else {
        var desiredBottom = area.height - target.top + 20;
        if (perch != null && perch.dy < target.top) {
          desiredBottom = math.max(
            desiredBottom,
            area.height - (perch.dy - _geoPerchSize / 2 - 12),
          );
        }
        if (desiredBottom > area.height - topLimit - 240) {
          top = topLimit;
        } else {
          bottom = desiredBottom;
        }
      }
    }

    final controller = ref.read(geoCompanionControllerProvider.notifier);
    return Positioned(
      left: 16,
      right: 16,
      top: top,
      bottom: bottom,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 340),
          child: TerraFadeSlideIn(
            offsetY: 8,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: palette.line),
                boxShadow: [
                  BoxShadow(
                    color: palette.dashboard.cardShadow,
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 6, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            guide.isTour
                                ? 'Langkah ${guide.index + 1}/${guide.steps.length}'
                                : 'Geo menunjuk',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TerraTypography.monoLabel(
                              palette.accent,
                              size: 11,
                              weight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: controller.dismissGuide,
                          tooltip: 'Tutup panduan',
                          icon: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: palette.textMuted,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            action.calloutTitle,
                            style: TerraTypography.section(
                              palette.textPrimary,
                              size: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            action.calloutBody,
                            style: TerraTypography.body(
                              palette.textSecondary,
                              size: 13,
                              height: 1.45,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (!guide.isTour)
                              OutlinedButton(
                                onPressed: () {
                                  controller.dismissGuide();
                                  widget.onAskGeo();
                                },
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 44),
                                  foregroundColor: palette.textPrimary,
                                  side: BorderSide(color: palette.line),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                child: const Text('Tanya Geo'),
                              ),
                            FilledButton(
                              onPressed: guide.isTour
                                  ? controller.nextGuideStep
                                  : controller.dismissGuide,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 44),
                                backgroundColor: palette.ctaBackground,
                                foregroundColor: palette.ctaForeground,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              child: Text(
                                guide.isTour
                                    ? (guide.isLast ? 'Selesai' : 'Lanjut')
                                    : 'Mengerti',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Menggambar coretan tangan pada [target]: garis luar tinta lalu inti
/// berwarna, sehingga terbaca di tema gelap maupun terang.
class GeoMarksPainter extends CustomPainter {
  const GeoMarksPainter({
    required this.shape,
    required this.target,
    required this.geo,
    required this.seed,
    required this.primaryProgress,
    required this.arrowProgress,
    required this.inkColor,
    required this.coreColor,
  });

  final GeoMarkShape shape;
  final Rect target;
  final Rect geo;
  final int seed;
  final double primaryProgress;
  final double arrowProgress;
  final Color inkColor;
  final Color coreColor;

  List<Offset> _primaryPoints() => switch (shape) {
    GeoMarkShape.box || GeoMarkShape.arrow => GeoMarkGeometry.boxPoints(target, seed),
    GeoMarkShape.circle => GeoMarkGeometry.circlePoints(target, seed),
    GeoMarkShape.underline => GeoMarkGeometry.underlinePoints(target, seed),
  };

  void _stroke(Canvas canvas, Path path) {
    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 5.6
      ..color = inkColor.withValues(alpha: 0.92);
    final core = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 3.0
      ..color = coreColor;
    canvas.drawPath(path, ink);
    canvas.drawPath(path, core);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (primaryProgress > 0) {
      final full = GeoMarkGeometry.buildPolylinePath(_primaryPoints());
      _stroke(canvas, GeoMarkGeometry.extractPartialPath(full, primaryProgress));
    }
    if (arrowProgress > 0) {
      final arrow = GeoMarkGeometry.arrowPoints(geo, target, seed + 7);
      if (arrow != null) {
        final shaft = GeoMarkGeometry.buildPolylinePath(arrow.shaft);
        _stroke(canvas, GeoMarkGeometry.extractPartialPath(shaft, arrowProgress));
        if (arrowProgress >= 0.85) {
          final headProgress = ((arrowProgress - 0.85) / 0.15).clamp(0.0, 1.0);
          for (final wing in arrow.head) {
            _stroke(
              canvas,
              GeoMarkGeometry.extractPartialPath(
                GeoMarkGeometry.buildPolylinePath(wing),
                headProgress,
              ),
            );
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(GeoMarksPainter old) =>
      old.shape != shape ||
      old.target != target ||
      old.geo != geo ||
      old.primaryProgress != primaryProgress ||
      old.arrowProgress != arrowProgress ||
      old.inkColor != inkColor ||
      old.coreColor != coreColor;
}
