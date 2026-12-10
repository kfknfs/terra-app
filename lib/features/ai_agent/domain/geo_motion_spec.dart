import 'dart:math' as math;
import 'dart:ui';

/// Suasana Geo yang menentukan gerak dan aura.
enum GeoCompanionMood { idle, thinking, speaking, guiding, alert, sleeping }

/// Angka gerak Geo di satu tempat. Detik, piksel logis, radian.
abstract final class GeoMotionSpec {
  static const double dockSize = 66;
  static const double dockMargin = 8;

  /// Napas melayang: amplitudo piksel dan periode detik.
  static const double hoverAmplitude = 3.6;
  static const double hoverPeriod = 2.6;
  static const double sleepHoverAmplitude = 1.2;
  static const double sleepHoverPeriod = 4.2;

  static const Duration autoSleepAfter = Duration(seconds: 50);
  static const Duration snapDuration = Duration(milliseconds: 360);
  static const Duration popDuration = Duration(milliseconds: 240);
  static const Duration flightDuration = Duration(milliseconds: 480);
  static const Duration guideExitDuration = Duration(milliseconds: 300);
  static const Duration chatPullInDuration = Duration(milliseconds: 520);
  static const Duration chatPullOutDuration = Duration(milliseconds: 340);
  static const Duration menuInDuration = Duration(milliseconds: 220);
  static const Duration menuOutDuration = Duration(milliseconds: 160);
  static const Duration tuckDuration = Duration(milliseconds: 320);
  static const Duration whisperDuration = Duration(milliseconds: 2600);

  /// Satu putaran cahaya aura saat berpikir atau memandu.
  static const Duration auraLap = Duration(milliseconds: 1600);

  /// Condong mengikuti kecepatan seret: radian per (piksel/detik), batas.
  static const double leanPerSpeed = 1 / 2600;
  static const double leanMax = 0.26;
  static const double stretchMax = 0.14;

  /// Seberapa jauh Geo masuk ke tepi saat dilipat (bagian yang tersisa).
  static const double tuckVisible = 24;

  static const Duration markStagger = Duration(milliseconds: 170);
  static const Duration boxDraw = Duration(milliseconds: 640);
  static const Duration circleDraw = Duration(milliseconds: 560);
  static const Duration underlineDraw = Duration(milliseconds: 420);
  static const Duration arrowDraw = Duration(milliseconds: 520);

  /// Kemiringan halus badan Geo mengikuti arah gerak saat terbang melengkung.
  static double flightTilt(Offset from, Offset to, double t) {
    final dx = to.dx - from.dx;
    if (dx.abs() < 1) {
      return 0;
    }
    final dir = dx >= 0 ? 1.0 : -1.0;
    final mag = math.max(0.06, math.min(0.22, dx.abs() / 600));
    return dir * mag * math.sin(t.clamp(0.0, 1.0) * math.pi);
  }

  /// Skala pendaratan teredam (`scaleX`, `scaleY`): memadat lembut saat
  /// menyentuh dock lalu kembali tepat ke `(1.0, 1.0)` di akhir kurva.
  static ({double scaleX, double scaleY}) landingSettle(double t) {
    final u = t.clamp(0.0, 1.0);
    final env = (1.0 - u) * (1.0 - u);
    final wave = -math.sin(u * math.pi * 2.0) * env;
    return (
      scaleX: 1.0 - 0.09 * wave,
      scaleY: 1.0 + 0.12 * wave,
    );
  }

  /// Menentukan sisi tempel dan status lipat saat Geo dilepas dari drag,
  /// mempertimbangkan posisi akhir dan kecepatan lemparan horizontal jari.
  static ({bool dockRight, bool tucked}) resolveDragDrop({
    required Offset center,
    required Offset velocity,
    required Size area,
  }) {
    final vx = velocity.dx;
    final beyondEdge = center.dx < 0 || center.dx > area.width;
    if (beyondEdge) {
      return (dockRight: center.dx >= area.width / 2, tucked: true);
    }
    if (vx.abs() >= 480) {
      final flingRight = vx > 0;
      final tuckIntoEdge =
          (flingRight && center.dx > area.width * 0.65 && vx > 680) ||
          (!flingRight && center.dx < area.width * 0.35 && vx < -680);
      return (dockRight: flingRight, tucked: tuckIntoEdge);
    }
    return (dockRight: center.dx >= area.width / 2, tucked: false);
  }
}

/// Pembangkit angka acak kecil dengan seed, supaya coretan identik tiap frame
/// dan berbeda antar tanda.
class GeoSeededRandom {
  GeoSeededRandom(int seed) : _state = (seed & 0xFFFFFFFF) == 0 ? 1 : seed & 0xFFFFFFFF;

  int _state;

  double next() {
    _state = (_state + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = _state;
    t = ((t ^ (t >> 15)) * (1 | t)) & 0xFFFFFFFF;
    t = ((t + (((t ^ (t >> 7)) * (61 | t)) & 0xFFFFFFFF)) ^ t) & 0xFFFFFFFF;
    return ((t ^ (t >> 14)) & 0xFFFFFFFF) / 4294967296;
  }
}

/// Bentuk garis dan jalur coretan tangan, murni geometri tanpa widget.
class GeoMarkGeometry {
  const GeoMarkGeometry._();

  static double _clamp(double v, double a, double b) =>
      math.max(a, math.min(b, v));

  /// Garis tepat di bawah teks, sedikit bergelombang dan naik di ujung.
  static List<Offset> underlinePoints(Rect rect, int seed) {
    final rng = GeoSeededRandom(seed);
    final n = _clamp((rect.width / 14).roundToDouble(), 6, 40).toInt();
    final y0 = rect.bottom + _clamp(rect.height * 0.22, 4, 7);
    final phase = rng.next() * math.pi * 2;
    final amp = math.min(1.4, rect.height * 0.06);
    final points = <Offset>[];
    for (var i = 0; i <= n; i++) {
      final u = i / n;
      points.add(
        Offset(
          rect.left - 2 + (rect.width + 4) * u,
          y0 +
              amp * math.sin(u * 5 + phase) +
              0.5 * amp * math.sin(u * 13 + phase * 1.7) -
              u * 1.1,
        ),
      );
    }
    return points;
  }

  /// Lingkaran longgar yang berjalan sedikit melewati titik awalnya.
  static List<Offset> circlePoints(Rect rect, int seed) {
    final rng = GeoSeededRandom(seed);
    const n = 64;
    final center = rect.center;
    const pad = 12.0;
    final rx = math.max(18.0, rect.width / 2 * 1.05 + pad);
    final ry = math.max(16.0, rect.height / 2 * 1.28 + pad + 2);
    final start = -math.pi * 0.78 + (rng.next() - 0.5) * 0.3;
    const sweep = math.pi * 2 * 1.07;
    final wobble = rng.next() * 6;
    final points = <Offset>[];
    for (var i = 0; i <= n; i++) {
      final u = i / n;
      final angle = start + sweep * u;
      final drift = 1 + 0.05 * u + 0.022 * math.sin(u * 9 + wobble);
      points.add(
        Offset(
          center.dx + rx * drift * math.cos(angle),
          center.dy + ry * drift * math.sin(angle),
        ),
      );
    }
    return points;
  }

  /// Bingkai membulat sekali jalan dari kiri atas, menutup sedikit lewat awal.
  static List<Offset> boxPoints(Rect rect, int seed) {
    final rng = GeoSeededRandom(seed);
    const pad = 9.0;
    final x = rect.left - pad;
    final y = rect.top - pad;
    final w = rect.width + pad * 2;
    final h = rect.height + pad * 2;
    final rad = math.min(12.0, math.min(w / 4, h / 4));
    const steps = 6;
    double jitter() => (rng.next() - 0.5) * 2.4;
    final points = <Offset>[];

    void line(double px, double py) =>
        points.add(Offset(px + jitter(), py + jitter()));

    void arc(double cx, double cy, double a, double b) {
      for (var i = 1; i <= steps; i++) {
        final t = a + (b - a) * i / steps;
        points.add(Offset(cx + rad * math.cos(t), cy + rad * math.sin(t)));
      }
    }

    void side(double x0, double y0, double x1, double y1) {
      final n = _clamp(
        (math.sqrt(math.pow(x1 - x0, 2) + math.pow(y1 - y0, 2)) / 60)
            .roundToDouble(),
        1,
        12,
      ).toInt();
      for (var i = 1; i <= n; i++) {
        line(x0 + (x1 - x0) * i / n, y0 + (y1 - y0) * i / n);
      }
    }

    points.add(Offset(x + rad, y));
    side(x + rad, y, x + w - rad, y);
    arc(x + w - rad, y + rad, -math.pi / 2, 0);
    side(x + w, y + rad, x + w, y + h - rad);
    arc(x + w - rad, y + h - rad, 0, math.pi / 2);
    side(x + w - rad, y + h, x + rad, y + h);
    arc(x + rad, y + h - rad, math.pi / 2, math.pi);
    side(x, y + h - rad, x, y + rad);
    arc(x + rad, y + rad, math.pi, math.pi * 1.5);
    points.add(Offset(x + rad + math.min(18.0, w * 0.12), y + 1.5));
    return points;
  }

  /// Titik pada tepi [rect] searah [to], didorong keluar sejauh [gap].
  static Offset edgeToward(Rect rect, Offset to, double gap) {
    final c = rect.center;
    final dx = to.dx - c.dx;
    final dy = to.dy - c.dy;
    final hx = rect.width / 2 + gap;
    final hy = rect.height / 2 + gap;
    final tx = dx == 0 ? double.infinity : hx / dx.abs();
    final ty = dy == 0 ? double.infinity : hy / dy.abs();
    final t = math.min(tx, ty);
    final k = t.isFinite ? math.min(t, 1.0) : 0.0;
    return Offset(c.dx + dx * k, c.dy + dy * k);
  }

  /// Panah melengkung dari [from] ke [to]. `null` bila kedua kotak terlalu
  /// dekat atau arahnya berlawanan.
  static GeoArrowGeometry? arrowPoints(Rect from, Rect to, int seed) {
    if (from.overlaps(to)) {
      return null;
    }
    final rng = GeoSeededRandom(seed);
    final c1 = from.center;
    final c2 = to.center;
    var a = edgeToward(from, c2, 5);
    var b = edgeToward(to, c1, 8);
    var dx = b.dx - a.dx;
    var dy = b.dy - a.dy;
    var len = math.sqrt(dx * dx + dy * dy);
    var usedSideArc = false;
    if (len < 36 && from.width < to.width * 0.6) {
      usedSideArc = true;
      final dir = c1.dx <= c2.dx ? 1.0 : -1.0;
      a = Offset(dir > 0 ? from.right + 5 : from.left - 5, c1.dy);
      final bx = _clamp(a.dx + dir * 56, to.left + 20, to.right - 20);
      final by = c1.dy >= c2.dy ? to.bottom + 9 : to.top - 9;
      b = Offset(bx, by);
      dx = b.dx - a.dx;
      dy = b.dy - a.dy;
      len = math.sqrt(dx * dx + dy * dy);
    }
    if (len < 18) {
      return null;
    }
    if (!usedSideArc && dx * (c2.dx - c1.dx) + dy * (c2.dy - c1.dy) <= 0) {
      return null;
    }
    final nx = -dy / len;
    final ny = dx / len;
    final mx = (a.dx + b.dx) / 2;
    final my = (a.dy + b.dy) / 2;
    final side = usedSideArc
        ? ((nx * (mx - c2.dx) + ny * (my - c2.dy)) >= 0 ? 1.0 : -1.0)
        : (rng.next() < 0.5 ? 1.0 : -1.0);
    final bow = _clamp(len * 0.18, 8, 46) * side;
    final mid = Offset(mx + nx * bow, my + ny * bow);
    final n = _clamp((len / 16).roundToDouble(), 8, 40).toInt();
    final shaft = <Offset>[];
    for (var i = 0; i <= n; i++) {
      final u = i / n;
      final v = 1 - u;
      shaft.add(
        Offset(
          v * v * a.dx + 2 * v * u * mid.dx + u * u * b.dx,
          v * v * a.dy + 2 * v * u * mid.dy + u * u * b.dy,
        ),
      );
    }
    final tx = b.dx - mid.dx;
    final ty = b.dy - mid.dy;
    final tl = math.sqrt(tx * tx + ty * ty);
    final ux = tl == 0 ? 1.0 : tx / tl;
    final uy = tl == 0 ? 0.0 : ty / tl;
    final size = _clamp(len * 0.18, 10, 16);
    Offset wing(double spread) {
      final cs = math.cos(spread);
      final sn = math.sin(spread);
      return Offset(
        b.dx - size * (ux * cs - uy * sn),
        b.dy - size * (uy * cs + ux * sn),
      );
    }

    return GeoArrowGeometry(
      shaft: shaft,
      head: [
        [wing(0.5), b],
        [wing(-0.5), b],
      ],
    );
  }

  static Path buildPolylinePath(List<Offset> points) {
    final path = Path();
    if (points.length < 2) {
      return path;
    }
    path.moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    return path;
  }

  /// Bagian awal [path] sepanjang [progress] (0..1), untuk efek digambar.
  static Path extractPartialPath(Path path, double progress) {
    final t = progress.clamp(0.0, 1.0);
    if (t >= 1) {
      return path;
    }
    final partial = Path();
    if (t <= 0) {
      return partial;
    }
    for (final metric in path.computeMetrics()) {
      partial.addPath(metric.extractPath(0, metric.length * t), Offset.zero);
    }
    return partial;
  }

  /// Titik pada lengkung kuadrat dari [from] ke [to] dengan lengkungan [bow].
  static Offset flightPoint(Offset from, Offset to, double t, {double bow = 0.2}) {
    final mid = Offset.lerp(from, to, 0.5)!;
    final delta = to - from;
    final control = Offset(
      mid.dx - delta.dy * bow,
      mid.dy + delta.dx * bow,
    );
    final u = 1 - t;
    return Offset(
      u * u * from.dx + 2 * u * t * control.dx + t * t * to.dx,
      u * u * from.dy + 2 * u * t * control.dy + t * t * to.dy,
    );
  }
}

class GeoArrowGeometry {
  const GeoArrowGeometry({required this.shaft, required this.head});

  final List<Offset> shaft;
  final List<List<Offset>> head;
}
