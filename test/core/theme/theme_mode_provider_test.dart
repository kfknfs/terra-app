import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:terra/core/theme/theme_mode_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('pilihan awal mengikuti sistem bila belum pernah memilih', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(themeModeProvider), ThemeMode.system);
  });

  test('toggle bergantian gelap dan terang lalu menyimpan pilihan', () async {
    final storage = InMemoryThemeModeStorage(ThemeMode.dark);
    final container = ProviderContainer(
      overrides: [themeModeStorageProvider.overrideWithValue(storage)],
    );
    addTearDown(container.dispose);

    expect(container.read(themeModeProvider), ThemeMode.dark);

    await container.read(themeModeProvider.notifier).toggle();
    expect(container.read(themeModeProvider), ThemeMode.light);
    expect(storage.read(), ThemeMode.light);

    await container.read(themeModeProvider.notifier).toggle();
    expect(container.read(themeModeProvider), ThemeMode.dark);
    expect(storage.read(), ThemeMode.dark);
  });

  test('setMode mengubah dan menyimpan pilihan terang, gelap, dan sistem', () async {
    final storage = InMemoryThemeModeStorage(ThemeMode.system);
    final container = ProviderContainer(
      overrides: [themeModeStorageProvider.overrideWithValue(storage)],
    );
    addTearDown(container.dispose);

    await container.read(themeModeProvider.notifier).setMode(ThemeMode.dark);
    expect(container.read(themeModeProvider), ThemeMode.dark);
    expect(storage.read(), ThemeMode.dark);

    await container.read(themeModeProvider.notifier).setMode(ThemeMode.light);
    expect(container.read(themeModeProvider), ThemeMode.light);
    expect(storage.read(), ThemeMode.light);

    await container.read(themeModeProvider.notifier).setMode(ThemeMode.system);
    expect(container.read(themeModeProvider), ThemeMode.system);
    expect(storage.read(), ThemeMode.system);
  });

  test('pilihan tersimpan dipakai lagi oleh container baru', () {
    final storage = InMemoryThemeModeStorage(ThemeMode.light);
    final container = ProviderContainer(
      overrides: [themeModeStorageProvider.overrideWithValue(storage)],
    );
    addTearDown(container.dispose);

    expect(container.read(themeModeProvider), ThemeMode.light);
  });

  test('SharedPreferences menyimpan, membaca, dan menghapus pilihan', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final storage = SharedPreferencesThemeModeStorage(preferences);

    expect(storage.read(), ThemeMode.system);

    await storage.write(ThemeMode.dark);
    expect(storage.read(), ThemeMode.dark);
    expect(
      SharedPreferencesThemeModeStorage(preferences).read(),
      ThemeMode.dark,
    );

    await storage.write(ThemeMode.light);
    expect(storage.read(), ThemeMode.light);

    await storage.write(ThemeMode.system);
    expect(storage.read(), ThemeMode.system);
    expect(preferences.containsKey(themeModePreferenceKey), isFalse);
  });
}
