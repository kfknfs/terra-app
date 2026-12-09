import 'package:flutter/material.dart';

/// Token durasi, kurva, dan komponen animasi TERRA yang menghormati
/// preferensi pengurangan gerak (`MediaQuery.disableAnimationsOf`).
abstract final class TerraMotion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration tab = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 240);
  static const Duration modal = Duration(milliseconds: 280);

  static const Curve curveOut = Curves.easeOutCubic;
  static const Curve curveIn = Curves.easeInCubic;

  static const double pressScale = 0.96;

  /// Mengembalikan `Duration.zero` saat pengurangan gerak diaktifkan.
  static Duration duration(BuildContext context, Duration base) {
    return MediaQuery.disableAnimationsOf(context) ? Duration.zero : base;
  }

  /// Membangun rute dialog standar TERRA dengan backdrop sinkron dan bypass GPU
  /// saat animasi selesai atau saat `disableAnimationsOf` aktif.
  static RawDialogRoute<T> buildModalRoute<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    required String barrierLabel,
    bool barrierDismissible = true,
    double barrierAlpha = 0.68,
  }) {
    return RawDialogRoute<T>(
      barrierDismissible: barrierDismissible,
      barrierLabel: barrierLabel,
      barrierColor: Colors.black.withValues(alpha: barrierAlpha),
      transitionDuration: duration(context, modal),
      pageBuilder: (dialogContext, _, _) => builder(dialogContext),
      transitionBuilder: (dialogContext, animation, _, child) {
        final reduceMotion = MediaQuery.disableAnimationsOf(dialogContext);
        return AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (_, builtChild) {
            final isReverse =
                animation.status == AnimationStatus.reverse ||
                animation.status == AnimationStatus.dismissed;
            final curve = isReverse ? curveIn : curveOut;
            final t = curve.transform(animation.value).clamp(0.0, 1.0);
            final settled = t >= 0.999;
            final faded = FadeTransition(
              opacity: settled
                  ? kAlwaysCompleteAnimation
                  : AlwaysStoppedAnimation<double>(t),
              child: builtChild,
            );
            final minScale = isReverse ? 0.97 : 0.94;
            return Transform.scale(
              scale: (settled || reduceMotion)
                  ? 1.0
                  : minScale + (1.0 - minScale) * t,
              child: faded,
            );
          },
        );
      },
    );
  }
}

/// Skala tekan taktil ringan (`0.96` selama `150 ms`) untuk kontrol interaktif.
class TerraTapScale extends StatefulWidget {
  const TerraTapScale({
    super.key,
    required this.child,
    this.enabled = true,
  });

  final Widget child;
  final bool enabled;

  @override
  State<TerraTapScale> createState() => _TerraTapScaleState();
}

class _TerraTapScaleState extends State<TerraTapScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || _pressed == value) {
      return;
    }
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final duration = TerraMotion.duration(context, TerraMotion.fast);

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed && widget.enabled ? TerraMotion.pressScale : 1.0,
        duration: duration,
        curve: TerraMotion.curveOut,
        child: widget.child,
      ),
    );
  }
}

/// Masuk satu kali (tanpa loop) dengan opacity + translasi vertikal ringan.
class TerraFadeSlideIn extends StatelessWidget {
  const TerraFadeSlideIn({
    super.key,
    required this.child,
    this.animate = true,
    this.offsetY = 8,
    this.duration = TerraMotion.medium,
  });

  final Widget child;
  final bool animate;
  final double offsetY;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final skip = !animate || MediaQuery.disableAnimationsOf(context);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: skip ? 1 : 0, end: 1),
      duration: skip ? Duration.zero : duration,
      curve: TerraMotion.curveOut,
      child: child,
      builder: (_, t, builtChild) {
        final clamped = t >= 0.999 ? 1.0 : t.clamp(0.0, 1.0);
        return FadeTransition(
          opacity: clamped >= 1.0
              ? kAlwaysCompleteAnimation
              : AlwaysStoppedAnimation<double>(clamped),
          child: Transform.translate(
            offset: Offset(0, (1.0 - clamped) * offsetY),
            child: builtChild,
          ),
        );
      },
    );
  }
}

/// Viewport tab yang mempertahankan seluruh anak tetap hidup seperti
/// `IndexedStack`, sambil memberi transisi halus saat berpindah tab.
class TerraTabViewport extends StatefulWidget {
  const TerraTabViewport({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  State<TerraTabViewport> createState() => _TerraTabViewportState();
}

class _TerraTabViewportState extends State<TerraTabViewport>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: TerraMotion.tab,
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(covariant TerraTabViewport oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stack = IndexedStack(
      index: widget.index,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          TickerMode(
            enabled: i == widget.index,
            child: RepaintBoundary(child: widget.children[i]),
          ),
      ],
    );

    return AnimatedBuilder(
      animation: _controller,
      child: stack,
      builder: (buildContext, builtChild) {
        final raw = MediaQuery.disableAnimationsOf(buildContext)
            ? 1.0
            : _controller.value.clamp(0.0, 1.0);
        final t = raw >= 0.999 ? 1.0 : TerraMotion.curveOut.transform(raw);
        return FadeTransition(
          opacity: t >= 1.0
              ? kAlwaysCompleteAnimation
              : AlwaysStoppedAnimation<double>(0.84 + 0.16 * t),
          child: Transform.translate(
            offset: t >= 1.0 ? Offset.zero : Offset(0, (1.0 - t) * 6.0),
            child: builtChild,
          ),
        );
      },
    );
  }
}
