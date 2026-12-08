import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../features/about/domain/app_changelog.dart';
import '../motion/terra_motion.dart';
import '../theme/terra_palette.dart';
import 'app_bootstrap.dart';

/// Gerbang splash TERRA yang menjalankan bootstrap layanan paralel dengan
/// durasi tampil minimum (default `1,8 detik`) sebelum masuk ke layar utama.
class TerraSplashGate extends StatefulWidget {
  const TerraSplashGate({
    super.key,
    required this.bootstrapTask,
    required this.childBuilder,
    this.minDuration = const Duration(milliseconds: 1800),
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
  String _statusMessage = 'Menyiapkan layanan TERRA...';
  AppBootstrapResult? _result;

  @override
  void initState() {
    super.initState();
    _exitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    final curved = CurvedAnimation(
      parent: _exitController,
      curve: TerraMotion.curveOut,
    );
    _exitOpacity = Tween<double>(begin: 1.0, end: 0.0).animate(curved);
    _exitScale = Tween<double>(begin: 1.0, end: 1.04).animate(curved);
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

/// Layar pembuka TERRA yang menyambung mulus dari splash native Android 12+.
class TerraSplashScreen extends StatefulWidget {
  const TerraSplashScreen({
    super.key,
    this.statusMessage = 'Menyiapkan layanan TERRA...',
    this.animate = true,
  });

  final String statusMessage;
  final bool animate;

  @override
  State<TerraSplashScreen> createState() => _TerraSplashScreenState();
}

class _TerraSplashScreenState extends State<TerraSplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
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
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      _pulseController.stop();
      _pulseController.value = 0.5;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = TerraPalette.of(context);
    final isDark = palette.brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF060B18) : const Color(0xFFF1F5F9);
    final glowColor = isDark
        ? const Color(0xFF1D4ED8).withValues(alpha: 0.24)
        : const Color(0xFF2563EB).withValues(alpha: 0.14);
    final trackColor = isDark
        ? const Color(0xFF1E293B)
        : const Color(0xFFE2E8F0);
    final logoCache = (88 * MediaQuery.devicePixelRatioOf(context))
        .round()
        .clamp(96, 384);

    final overlayStyle =
        (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: Colors.transparent,
              systemNavigationBarColor: bgColor,
              systemNavigationBarDividerColor: Colors.transparent,
              systemNavigationBarIconBrightness: isDark
                  ? Brightness.light
                  : Brightness.dark,
            );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        backgroundColor: bgColor,
        body: SizedBox.expand(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.18),
                radius: 0.95,
                colors: [glowColor, bgColor],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                  const Spacer(flex: 3),
                  RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: _pulseController,
                      builder: (_, child) {
                        final t = Curves.easeInOut.transform(
                          _pulseController.value,
                        );
                        return DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(
                                  0xFF2563EB,
                                ).withValues(alpha: (isDark ? 0.28 : 0.16) + 0.12 * t),
                                blurRadius: 24 + 10 * t,
                                spreadRadius: 1 + 2 * t,
                              ),
                            ],
                          ),
                          child: child,
                        );
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: Image.asset(
                          'assets/images/terra_logo_badge.png',
                          width: 88,
                          height: 88,
                          cacheWidth: logoCache,
                          cacheHeight: logoCache,
                          gaplessPlayback: true,
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.high,
                          semanticLabel: 'Logo TERRA',
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'TERRA',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 3.0,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Pemantau Lereng Longsor IoT',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: palette.textSecondary,
                    ),
                  ),
                  const Spacer(flex: 2),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 220),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RepaintBoundary(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: SizedBox(
                              height: 4,
                              child: widget.animate
                                  ? LinearProgressIndicator(
                                      backgroundColor: trackColor,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        palette.accent,
                                      ),
                                    )
                                  : LinearProgressIndicator(
                                      value: 0.68,
                                      backgroundColor: trackColor,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        palette.accent,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          widget.statusMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: palette.textMuted,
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
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: palette.textMuted,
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
