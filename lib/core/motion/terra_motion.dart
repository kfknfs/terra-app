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
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (!animate || reduceMotion) {
      return child;
    }

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration,
      curve: TerraMotion.curveOut,
      child: child,
      builder: (_, t, builtChild) {
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1.0 - t) * offsetY),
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
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final stack = IndexedStack(
      index: widget.index,
      children: widget.children,
    );

    if (reduceMotion) {
      return stack;
    }

    return AnimatedBuilder(
      animation: _controller,
      child: stack,
      builder: (_, builtChild) {
        if (_controller.value >= 1.0) {
          return builtChild!;
        }
        final t = TerraMotion.curveOut.transform(
          _controller.value.clamp(0.0, 1.0),
        );
        return Opacity(
          opacity: 0.84 + 0.16 * t,
          child: Transform.translate(
            offset: Offset(0, (1.0 - t) * 6.0),
            child: builtChild,
          ),
        );
      },
    );
  }
}
