import 'package:flutter_test/flutter_test.dart';
import 'package:terra/features/auth/data/mock_auth_repository.dart';

void main() {
  test('mock masuk lalu keluar memancarkan perubahan pengguna', () async {
    final repo = MockAuthRepository(signInDelay: Duration.zero);
    addTearDown(repo.dispose);

    final peristiwa = <String?>[];
    final langganan = repo.authStateChanges.listen(
      (user) => peristiwa.add(user?.namaTampilan),
    );
    addTearDown(langganan.cancel);

    await pumpEventQueue();
    final user = await repo.signInWithGoogle();
    await pumpEventQueue();
    await repo.signOut();
    await pumpEventQueue();

    expect(user.namaTampilan, 'Kafka (mock)');
    expect(peristiwa, [null, 'Kafka (mock)', null]);
  });
}
