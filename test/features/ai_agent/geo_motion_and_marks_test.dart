import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:terra/features/ai_agent/domain/geo_actions.dart';
import 'package:terra/features/ai_agent/domain/geo_motion_spec.dart';
import 'package:terra/features/ai_agent/presentation/widgets/geo_living_mascot.dart';
import 'package:terra/features/ai_agent/providers/geo_companion_providers.dart';

void main() {
  const target = Rect.fromLTWH(40, 200, 220, 80);

  group('GeoSeededRandom', () {
    test('seed yang sama menghasilkan urutan yang sama', () {
      final a = GeoSeededRandom(42);
      final b = GeoSeededRandom(42);
      expect([for (var i = 0; i < 5; i++) a.next()], [
        for (var i = 0; i < 5; i++) b.next(),
      ]);
    });

    test('nilai selalu berada di 0 sampai 1', () {
      final rng = GeoSeededRandom(7);
      for (var i = 0; i < 200; i++) {
        final v = rng.next();
        expect(v, inInclusiveRange(0.0, 1.0));
      }
    });
  });

  group('GeoMarkGeometry', () {
    test('garis bawah ada di bawah target dan deterministik', () {
      final one = GeoMarkGeometry.underlinePoints(target, 5);
      final two = GeoMarkGeometry.underlinePoints(target, 5);
      expect(one.length, greaterThan(6));
      expect(one, two);
      for (final p in one) {
        expect(p.dy, greaterThan(target.bottom));
      }
      expect(one.first.dx, closeTo(target.left - 2, 0.01));
    });

    test('lingkaran berjalan sedikit melewati titik awal', () {
      final points = GeoMarkGeometry.circlePoints(target, 3);
      expect(points.length, 65);
      expect(points.first, isNot(points.last));
      for (final p in points) {
        expect((p - target.center).distance, greaterThan(target.height / 2));
      }
    });

    test('bingkai membentang di luar target dan memakai seed berbeda', () {
      final a = GeoMarkGeometry.boxPoints(target, 1);
      final b = GeoMarkGeometry.boxPoints(target, 2);
      expect(a, isNot(b));
      final bounds = a.fold<Rect>(
        Rect.fromPoints(a.first, a.first),
        (acc, p) => acc.expandToInclude(Rect.fromPoints(p, p)),
      );
      expect(bounds.left, lessThan(target.left));
      expect(bounds.top, lessThan(target.top));
      expect(bounds.right, greaterThan(target.right));
      expect(bounds.bottom, greaterThan(target.bottom));
    });

    test('panah null saat kedua kotak menumpuk', () {
      expect(GeoMarkGeometry.arrowPoints(target, target, 9), isNull);
    });

    test('panah menuju target dengan dua sayap kepala', () {
      const geo = Rect.fromLTWH(40, 40, 48, 48);
      final arrow = GeoMarkGeometry.arrowPoints(geo, target, 9);
      expect(arrow, isNotNull);
      expect(arrow!.head.length, 2);
      expect(arrow.shaft.length, greaterThanOrEqualTo(9));
      final start = arrow.shaft.first;
      final end = arrow.shaft.last;
      expect((end - target.center).distance,
          lessThan((start - target.center).distance));
    });

    test('jalur sebagian hanya sepanjang progres yang diminta', () {
      final full = GeoMarkGeometry.buildPolylinePath(
        const [Offset(0, 0), Offset(100, 0)],
      );
      double lengthOf(Path p) =>
          p.computeMetrics().fold<double>(0, (sum, m) => sum + m.length);
      expect(lengthOf(GeoMarkGeometry.extractPartialPath(full, 0.5)),
          closeTo(50, 0.01));
      expect(lengthOf(GeoMarkGeometry.extractPartialPath(full, 0)), 0);
      expect(lengthOf(GeoMarkGeometry.extractPartialPath(full, 1)),
          closeTo(100, 0.01));
    });

    test('titik terbang berawal di asal dan berakhir di tujuan', () {
      const from = Offset(300, 600);
      const to = Offset(60, 200);
      expect(GeoMarkGeometry.flightPoint(from, to, 0), from);
      final end = GeoMarkGeometry.flightPoint(from, to, 1);
      expect((end - to).distance, lessThan(0.001));
      final mid = GeoMarkGeometry.flightPoint(from, to, 0.5);
      final straightMid = Offset.lerp(from, to, 0.5)!;
      expect((mid - straightMid).distance, greaterThan(1));
    });

    test('flightTilt nol di ujung, memuncak di tengah, dan terbatasi', () {
      const rightFrom = Offset(40, 500);
      const rightTo = Offset(280, 220);
      expect(GeoMotionSpec.flightTilt(rightFrom, rightTo, 0), closeTo(0, 1e-6));
      expect(GeoMotionSpec.flightTilt(rightFrom, rightTo, 1), closeTo(0, 1e-6));
      final midRight = GeoMotionSpec.flightTilt(rightFrom, rightTo, 0.5);
      expect(midRight, greaterThan(0));
      expect(midRight, inInclusiveRange(-0.22, 0.22));
      final midLeft = GeoMotionSpec.flightTilt(rightTo, rightFrom, 0.5);
      expect(midLeft, lessThan(0));
      expect(midLeft, inInclusiveRange(-0.22, 0.22));
    });

    test('landingSettle memadat lembut lalu kembali tepat ke 1.0', () {
      final start = GeoMotionSpec.landingSettle(0);
      expect(start.scaleX, closeTo(1.0, 1e-6));
      expect(start.scaleY, closeTo(1.0, 1e-6));

      final cushion = GeoMotionSpec.landingSettle(0.25);
      expect(cushion.scaleY, lessThan(1.0));
      expect(cushion.scaleX, greaterThan(1.0));

      final end = GeoMotionSpec.landingSettle(1);
      expect(end.scaleX, closeTo(1.0, 1e-6));
      expect(end.scaleY, closeTo(1.0, 1e-6));
    });

    test('resolveDragDrop membedakan seret lambat, lempar lintas layar, dan lipat tepi', () {
      const area = Size(360, 760);
      final slowLeft = GeoMotionSpec.resolveDragDrop(
        center: const Offset(100, 300),
        velocity: Offset.zero,
        area: area,
      );
      expect(slowLeft.dockRight, isFalse);
      expect(slowLeft.tucked, isFalse);

      final flingRight = GeoMotionSpec.resolveDragDrop(
        center: const Offset(120, 300),
        velocity: const Offset(620, 0),
        area: area,
      );
      expect(flingRight.dockRight, isTrue);
      expect(flingRight.tucked, isFalse);

      final flingTuckRight = GeoMotionSpec.resolveDragDrop(
        center: const Offset(300, 300),
        velocity: const Offset(900, 0),
        area: area,
      );
      expect(flingTuckRight.dockRight, isTrue);
      expect(flingTuckRight.tucked, isTrue);
    });
  });

  group('Aksi dan tag Geo', () {
    test('GeoTargetId.fromWire membaca nama kawat dan menolak yang asing', () {
      expect(GeoTargetId.fromWire('history_filter'), GeoTargetId.historyFilter);
      expect(GeoTargetId.fromWire(' ABOUT_WARNING_SOUND '),
          GeoTargetId.aboutWarningSound);
      expect(GeoTargetId.fromWire('tidak_ada'), isNull);
    });

    test('setiap target punya aksi katalog dengan tab yang sah', () {
      for (final id in GeoTargetId.values) {
        final action = GeoAction.forTarget(id);
        expect(action.target, id);
        expect(action.label, isNotEmpty);
        expect(id.tabIndex, inInclusiveRange(0, 2));
      }
    });

    test('tur cepat berisi 4 langkah bertanda tur', () {
      expect(terraQuickTourSteps.length, 4);
      expect(terraQuickTourSteps.every((a) => a.isTour), isTrue);
    });

    test('parseGeoActionTags mengambil tag, membuang yang asing dan ganda', () {
      final parsed = parseGeoActionTags(
        'Tombolnya ada di sini.\n[ACTION:history_export_csv]\n'
        '[ACTION:history_export_csv]\n[ACTION:ngawur]\n',
      );
      expect(parsed.actions.length, 1);
      expect(parsed.actions.single.target, GeoTargetId.historyExportCsv);
      expect(parsed.text, 'Tombolnya ada di sini.');
      expect(parsed.text.contains('[ACTION'), isFalse);
    });

    test('teks tanpa tag dikembalikan utuh', () {
      final parsed = parseGeoActionTags('Halo dari Geo.');
      expect(parsed.text, 'Halo dari Geo.');
      expect(parsed.actions, isEmpty);
    });
  });

  group('Posisi dock', () {
    const area = Size(360, 700);

    test('menempel ke kanan dan masuk batas aman', () {
      final c = geoDockCenter(area, const GeoDockPlacement(), topInset: 24);
      expect(c.dx, area.width - GeoMotionSpec.dockMargin - GeoMotionSpec.dockSize / 2);
      expect(c.dy, greaterThan(24));
      expect(c.dy, lessThan(area.height));
    });

    test('menempel ke kiri saat dockRight false', () {
      final c = geoDockCenter(
        area,
        const GeoDockPlacement(dockRight: false),
      );
      expect(c.dx, GeoMotionSpec.dockMargin + GeoMotionSpec.dockSize / 2);
    });

    test('saat dilipat hanya sisa tipis yang terlihat', () {
      final open = geoDockCenter(area, const GeoDockPlacement());
      final tucked = geoDockCenter(
        area,
        const GeoDockPlacement(tucked: true),
      );
      expect(tucked.dx - open.dx,
          closeTo(GeoMotionSpec.dockSize - GeoMotionSpec.tuckVisible, 0.001));
    });

    test('yFraction dibatasi 0 sampai 1', () {
      expect(const GeoDockPlacement().copyWith(yFraction: 4).yFraction, 1);
      expect(const GeoDockPlacement().copyWith(yFraction: -2).yFraction, 0);
    });
  });
}
