import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:indie_frequency/features/profile/data/local_profile_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('local profile photos and data URIs are isolated by account ID', () async {
    SharedPreferences.setMockInitialValues({});
    final store = LocalProfileStore();
    final accountA = Uint8List.fromList([1, 2, 3]);
    final accountB = Uint8List.fromList([8, 9, 10]);

    await store.saveAvatarBytes(accountA, userId: 'account-a');
    await store.saveAvatarBytes(accountB, userId: 'account-b');

    expect(await store.loadAvatarBytes(userId: 'account-a'), accountA);
    expect(await store.loadAvatarBytes(userId: 'account-b'), accountB);
    expect(await store.loadAvatarBytes(), isNull);
    expect(
      await store.loadAvatarUrl(userId: 'account-a'),
      startsWith('data:image/jpeg;base64,'),
    );
    expect(
      await store.loadAvatarUrl(userId: 'account-b'),
      startsWith('data:image/jpeg;base64,'),
    );
  });
}
