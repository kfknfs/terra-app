import 'package:flutter_test/flutter_test.dart';
import 'package:terra/core/config/app_config.dart';

void main() {
  group('pilihModeMock', () {
    test('debug dengan USE_MOCK=true memakai mock', () {
      expect(pilihModeMock(buildRilis: false, mockDiminta: true), isTrue);
    });

    test('debug tanpa USE_MOCK memakai Firebase', () {
      expect(pilihModeMock(buildRilis: false, mockDiminta: false), isFalse);
    });

    test('build rilis tidak pernah memakai mock', () {
      expect(pilihModeMock(buildRilis: true, mockDiminta: true), isFalse);
    });
  });
}
