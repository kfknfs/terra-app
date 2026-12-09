import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/theme/app_theme.dart';
import 'package:terra/core/theme/theme_mode_provider.dart';
import 'package:terra/features/auth/presentation/login_screen.dart';
import 'package:terra/features/auth/presentation/widgets/terra_login_background.dart';
import 'package:terra/features/auth/presentation/widgets/terra_login_footer.dart';
import 'package:terra/features/auth/presentation/widgets/terra_login_status.dart';
import 'package:terra/features/auth/presentation/widgets/terra_welcome_card.dart';

Widget _bungkus(ThemeModeStorage storage) {
  return ProviderScope(
    overrides: [themeModeStorageProvider.overrideWithValue(storage)],
    child: Consumer(
      builder: (context, ref, _) {
        return MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ref.watch(themeModeProvider),
          home: const LoginScreen(),
        );
      },
    ),
  );
}

Future<void> _pumpLogin(
  WidgetTester tester, {
  required ThemeModeStorage storage,
  required Size size,
  double bottomInset = 0,
  double keyboardInset = 0,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.padding = FakeViewPadding(bottom: bottomInset);
  tester.view.viewInsets = FakeViewPadding(bottom: keyboardInset);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetPadding);
  addTearDown(tester.view.resetViewInsets);

  await tester.pumpWidget(_bungkus(storage));
  await tester.pumpAndSettle();
}

Finder get _logoTerra => find.byWidgetPredicate(
  (widget) => widget is Image && widget.semanticLabel == 'Logo TERRA',
);

Finder get _logoGoogle => find.byWidgetPredicate((widget) {
  if (widget is! Image) {
    return false;
  }
  final provider = widget.image;
  final resolved = provider is ResizeImage ? provider.imageProvider : provider;
  return resolved is AssetImage &&
      resolved.assetName == 'assets/icons/logo_google.png';
});

void main() {
  testWidgets('tombol tema berganti gelap ke terang dan sebaliknya', (
    tester,
  ) async {
    final storage = InMemoryThemeModeStorage(ThemeMode.dark);
    await _pumpLogin(tester, storage: storage, size: const Size(412, 915));

    expect(find.byIcon(Icons.wb_sunny_outlined), findsOneWidget);
    expect(find.byTooltip('Ganti ke tema terang'), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );

    await tester.tap(find.byTooltip('Ganti ke tema terang'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);
    expect(find.byTooltip('Ganti ke tema gelap'), findsOneWidget);
    expect(storage.read(), ThemeMode.light);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );

    await tester.tap(find.byTooltip('Ganti ke tema gelap'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.wb_sunny_outlined), findsOneWidget);
    expect(storage.read(), ThemeMode.dark);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pilihan tema tersimpan dipakai saat layar dibuka lagi', (
    tester,
  ) async {
    final storage = InMemoryThemeModeStorage(ThemeMode.light);
    await _pumpLogin(tester, storage: storage, size: const Size(412, 915));

    expect(find.byIcon(Icons.dark_mode_outlined), findsOneWidget);
    expect(find.byTooltip('Ganti ke tema gelap'), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );
  });

  testWidgets('logo Google memakai aset asli 20x20 tanpa tint', (tester) async {
    await _pumpLogin(
      tester,
      storage: InMemoryThemeModeStorage(ThemeMode.dark),
      size: const Size(412, 915),
    );

    expect(_logoGoogle, findsOneWidget);
    final image = tester.widget<Image>(_logoGoogle);
    expect(image.width, 20);
    expect(image.height, 20);
    expect(image.filterQuality, FilterQuality.high);
    expect(image.color, isNull);
  });

  testWidgets('layar tinggi 412x915: logo tidak menempel dan kartu di dasar', (
    tester,
  ) async {
    const height = 915.0;
    const bottomInset = 24.0;
    await _pumpLogin(
      tester,
      storage: InMemoryThemeModeStorage(ThemeMode.dark),
      size: const Size(412, height),
      bottomInset: bottomInset,
    );

    expect(tester.takeException(), isNull);

    final cardRect = tester.getRect(find.byType(TerraWelcomeCard));
    final footerRect = tester.getRect(find.byType(TerraLoginFooter));
    final pillRect = tester.getRect(find.byType(TerraStatusPill));
    final logoRect = tester.getRect(_logoTerra);
    final scale = (412 / 390).clamp(0.9, 1.12).toDouble();

    expect(cardRect.bottom, closeTo(height, 0.6));
    expect(footerRect.bottom, closeTo(height - (22 * scale + bottomInset), 1));
    expect(logoRect.top - pillRect.bottom, greaterThanOrEqualTo(16));
    expect(cardRect.top, greaterThan(logoRect.bottom));
  });

  testWidgets('layar pendek 360x640 tetap dapat digulir tanpa overflow', (
    tester,
  ) async {
    await _pumpLogin(
      tester,
      storage: InMemoryThemeModeStorage(ThemeMode.dark),
      size: const Size(360, 640),
      bottomInset: 24,
    );

    expect(tester.takeException(), isNull);

    final scrollable = tester.state<ScrollableState>(
      find.byType(Scrollable).first,
    );
    expect(scrollable.position.maxScrollExtent, greaterThan(0));

    await tester.ensureVisible(find.byType(TerraLoginFooter));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(TerraLoginFooter), findsOneWidget);
  });

  testWidgets(
    'keyboard 360x640 tidak membuat overflow dan tetap bisa digulir',
    (tester) async {
      await _pumpLogin(
        tester,
        storage: InMemoryThemeModeStorage(ThemeMode.dark),
        size: const Size(360, 640),
        bottomInset: 24,
        keyboardInset: 300,
      );

      expect(tester.takeException(), isNull);

      final scrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      expect(scrollable.position.maxScrollExtent, greaterThan(0));

      await tester.drag(find.byType(CustomScrollView), const Offset(0, -200));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'visual awal: pegunungan dan kartu sambutan tampil tanpa chip/catatan padat di 360dp',
    (tester) async {
      await _pumpLogin(
        tester,
        storage: InMemoryThemeModeStorage(ThemeMode.dark),
        size: const Size(360, 640),
        bottomInset: 24,
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(TerraLoginBackground), findsOneWidget);
      expect(find.byType(TerraWelcomeCard), findsOneWidget);
      expect(find.text('Selamat datang'), findsOneWidget);
      expect(find.text('Masuk dengan Google'), findsOneWidget);

      // Bagian yang terlalu padat sudah dipangkas dari desain awal.
      expect(find.text('Real-time'), findsNothing);
      expect(find.text('Notifikasi'), findsNothing);
      expect(find.text('Multi-sensor'), findsNothing);
      expect(find.textContaining('Autentikasi lewat Firebase'), findsNothing);
    },
  );
}
