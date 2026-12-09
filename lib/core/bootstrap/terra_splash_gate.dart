import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../features/about/domain/app_changelog.dart';
import '../motion/terra_motion.dart';
import '../theme/terra_palette.dart';
import '../theme/terra_typography.dart';
import '../widgets/terra_topo_painter.dart';
import 'app_bootstrap.dart';

/// Gerbang splash TERRA yang menjalankan bootstrap layanan paralel dengan
/// durasi transisi ringkas (`450 ms`) agar tidak menunda akses darurat.
class TerraSplashGate extends StatefulWidget {
  const TerraSplashGate({
    super.key,
    required this.bootstrapTask,
    required this.childBuilder,
    this.minDuration = const Duration(milliseconds: 450),
  });

  final AppBootstrapTask bootstrapTask;
  final Widget Function(Object? startupError) childBuilder;
  final Duration minDuration;

  @override
  State<TerraSplashGate> createState() => _TerraSplashGateState();
}

class _TerraSplashGateState extends State<TerraSplashGate>
    with SingleTickerProviderStateMixin {
  late final AnimationController _exitController;
  late final Animation<double> _exitOpacity;
  late final Animation<double> _exitScale;

  bool _started = false;
  bool _showSplash = true;
  bool _exiting = false;
  String _statusMessage = 'Menyiapkan instrumen TERRA...';
  AppBootstrapResult? _result;

  @override
  void initState() {
    super.initState();
    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
    );
    final curved = CurvedAnimation(
      parent: _exitController,
      curve: TerraMotion.curveOut,
    );
    _exitOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(curved);
    _exitScale = Tween<double>(begin: 1.0, end: 1.02).animate(curved);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) {
      return;
    }
    _started = true;
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    unawaited(_runBootstrap(disableAnimations: disableAnimations));
  }

  Future<void> _runBootstrap({required bool disableAnimations}) async {
    final effectiveDelay = disableAnimations
        ? Duration.zero
        : widget.minDuration;

    final delayFuture = effectiveDelay > Duration.zero
        ? Future<void>.delayed(effectiveDelay)
        : Future<void>.value();

    final taskFuture = widget.bootstrapTask((stage) {
      if (mounted && stage != _statusMessage) {
        setState(() => _statusMessage = stage);
      }
    });

    final results = await Future.wait<Object?>([taskFuture, delayFuture]);
    if (!mounted) {
      return;
    }

    final bootstrapResult =
        (results.first as AppBootstrapResult?) ?? const AppBootstrapResult();

    if (disableAnimations) {
      setState(() {
        _result = bootstrapResult;
        _showSplash = false;
      });
      return;
    }

    setState(() {
      _result = bootstrapResult;
      _exiting = true;
    });
    await _exitController.forward();
    if (!mounted) {
      return;
    }
    setState(() {
      _showSplash = false;
      _exiting = false;
    });
  }

  @override
  void dispose() {
    _exitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    if (!_showSplash && result != null) {
      return widget.childBuilder(result.startupError);
    }

    final splash = TerraSplashScreen(statusMessage: _statusMessage);

    if (result == null) {
      return splash;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.childBuilder(result.startupError),
        IgnorePointer(
          ignoring: _exiting,
          child: FadeTransition(
            opacity: _exitOpacity,
            child: ScaleTransition(scale: _exitScale, child: splash),
          ),
        ),
      ],
    );
  }
}

/// Layar pembuka TERRA dengan kanvas Navy/Slate hybrid dan kontur topografi
/// halus selaras palet tema aktif.
class TerraSplashScreen extends StatefulWidget {
  const TerraSplashScreen({
    super.key,
    this.statusMessage = 'Menyiapkan instrumen TERRA...',
    this.animate = true,
  });

  final String statusMessage;
  final bool animate;

  @override
  State<TerraSplashScreen> createState() => _TerraSplashScreenState();
}

class _TerraSplashScreenState extends State<TerraSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sweepController;

  @override
  void initState() {
    super.initState();
    _sweepController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimationState();
  }

  @override
  void didUpdateWidget(covariant TerraSplashScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate != widget.animate) {
      _syncAnimationState();
    }
  }

  void _syncAnimationState() {
    final shouldRun = widget.animate && !MediaQuery.disableAnimationsOf(context);
    if (shouldRun) {
      if (!_sweepController.isAnimating) {
        _sweepController.repeat();
      }
    } else {
      _sweepController.stop();
      _sweepController.value = 0.55;
    }
  }

  @override
  void dispose() {
    _sweepController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;
    final logoCache = (72 * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(96, 320);

    final overlayStyle =
        (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: palette.background,
              systemNavigationBarDividerColor: Colors.transparent,
              systemNavigationBarIconBrightness: isDark
                  ? Brightness.light
                  : Brightness.dark,
            );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        backgroundColor: palette.background,
        body: SizedBox.expand(
          child: Stack(
            fit: StackFit.expand,
            children: [
              const TerraTopoBackground(
                centerAlignment: Alignment(0, -0.14),
                ringCount: 6,
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Spacer(flex: 3),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: palette.line),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.asset(
                            'assets/images/terra_logo_badge.png',
                            width: 68,
                            height: 68,
                            cacheWidth: logoCache,
                            cacheHeight: logoCache,
                            gaplessPlayback: true,
                            fit: BoxFit.cover,
                            filterQuality: FilterQuality.high,
                            semanticLabel: 'Logo TERRA',
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'TERRA',
                        style: TerraTypography.display(
                          palette.textPrimary,
                          size: 26,
                        ).copyWith(letterSpacing: 4.0),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Pemantau Lereng Longsor IoT',
                        textAlign: TextAlign.center,
                        style: TerraTypography.body(
                          palette.textSecondary,
                          size: 13,
                        ),
                      ),
                      const Spacer(flex: 2),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            RepaintBoundary(
                              child: SizedBox(
                                width: 144,
                                height: 2.5,
                                child: AnimatedBuilder(
                                  animation: _sweepController,
                                  builder: (_, _) {
                                    final t = _sweepController.value;
                                      return CustomPaint(
                                        painter: _DatumSweepPainter(
                                          progress: t,
                                          trackColor: palette.line,
                                          barColor: palette.accent,
                                          indeterminate:
                                              widget.animate &&
                                              !MediaQuery.disableAnimationsOf(
                                                context,
                                              ),
                                        ),
                                      );
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              widget.statusMessage,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TerraTypography.monoLabel(
                                palette.textMuted,
                                size: 11,
                                weight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${AppVersionMeta.displayVersion} · IK-2B Aphelion',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TerraTypography.monoLabel(
                          palette.textMuted,
                          size: 11,
                          weight: FontWeight.w500,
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
    );
  }
}

class _DatumSweepPainter extends CustomPainter {
  const _DatumSweepPainter({
    required this.progress,
    required this.trackColor,
    required this.barColor,
    required this.indeterminate,
  });

  final double progress;
  final Color trackColor;
  final Color barColor;
  final bool indeterminate;

  @override
  void paint(Canvas canvas, Size size) {
    final trackPaint = Paint()
      ..color = trackColor
      ..strokeWidth = size.height
      ..strokeCap = StrokeCap.round;
    final y = size.height / 2;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), trackPaint);

    final barPaint = Paint()
      ..color = barColor
      ..strokeWidth = size.height
      ..strokeCap = StrokeCap.round;

    if (!indeterminate) {
      canvas.drawLine(Offset(0, y), Offset(size.width * 0.65, y), barPaint);
      return;
    }

    final segWidth = size.width * 0.36;
    final start = (size.width + segWidth) * progress - segWidth;
    final x1 = start.clamp(0.0, size.width);
    final x2 = (start + segWidth).clamp(0.0, size.width);
    if (x2 > x1) {
      canvas.drawLine(Offset(x1, y), Offset(x2, y), barPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DatumSweepPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.barColor != barColor ||
        oldDelegate.indeterminate != indeterminate;
  }
}
