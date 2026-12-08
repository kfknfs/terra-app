import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:terra/features/notifications/providers/warning_sound_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SharedPreferencesWarningSoundStorage', () {
    setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

    test('default true saat belum pernah diubah', () async {
      final preferences = await SharedPreferences.getInstance();

      expect(SharedPreferencesWarningSoundStorage(preferences).read(), isTrue);
    });

    test('nilai tersimpan dan terbaca ulang', () async {
      final preferences = await SharedPreferences.getInstance();
      final storage = SharedPreferencesWarningSoundStorage(preferences);

      await storage.write(false);

      expect(storage.read(), isFalse);
      expect(preferences.getBool(warningSoundPreferenceKey), isFalse);

      // Instance storage baru membaca nilai tersimpan yang sama.
      final reread = SharedPreferencesWarningSoundStorage(preferences);
      expect(reread.read(), isFalse);

      await storage.write(true);
      expect(reread.read(), isTrue);
    });

    test('kunci global perangkat, bukan per-UID', () async {
      expect(warningSoundPreferenceKey, 'warning_sound_enabled');

      final preferences = await SharedPreferences.getInstance();
      await SharedPreferencesWarningSoundStorage(preferences).write(false);

      final keys = preferences.getKeys();
      expect(keys, contains(warningSoundPreferenceKey));
      expect(
        keys.where((key) {
          final lower = key.toLowerCase();
          return lower.contains('uid') ||
              lower.contains('user') ||
              lower.contains('email');
        }),
        isEmpty,
      );
    });
  });

  group('warningSoundEnabledProvider', () {
    test('default aktif dan perubahan tersimpan', () async {
      final storage = InMemoryWarningSoundStorage();
      final container = ProviderContainer(
        overrides: [warningSoundStorageProvider.overrideWithValue(storage)],
      );
      addTearDown(container.dispose);

      expect(container.read(warningSoundEnabledProvider), isTrue);
      expect(storage.read(), isTrue);

      await container.read(warningSoundEnabledProvider.notifier).setEnabled(false);

      expect(container.read(warningSoundEnabledProvider), isFalse);
      expect(storage.read(), isFalse);

      await container.read(warningSoundEnabledProvider.notifier).toggle();

      expect(container.read(warningSoundEnabledProvider), isTrue);
      expect(storage.read(), isTrue);
    });

    test('storage awal false dibaca saat build', () {
      final container = ProviderContainer(
        overrides: [
          warningSoundStorageProvider.overrideWithValue(
            InMemoryWarningSoundStorage(false),
          ),
        ],
      );
      addTearDown(container.dispose);

      expect(container.read(warningSoundEnabledProvider), isFalse);
    });
  });
}
