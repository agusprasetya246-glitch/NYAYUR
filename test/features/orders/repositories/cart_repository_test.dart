import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/features/orders/repositories/cart_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../fakes/fake_cart_repository.dart';

void main() {
  late CartRepository repository;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // Hanya menguji penyimpanan lokal shared_preferences tanpa jaringan.
    repository = CartRepository(
      SupabaseClient('https://contoh.supabase.co', 'dummy-anon-key'),
    );
  });

  test('simpan, muat, dan pisahkan keranjang per akun (KR-01)', () async {
    final itemB1 = sampleCartItem(productId: 'p1', name: 'Bayam');
    final itemB2 = sampleCartItem(productId: 'p2', name: 'Wortel');

    await repository.save('buyer-1', [itemB1]);
    await repository.save('buyer-2', [itemB2]);

    final loadedB1 = await repository.load('buyer-1');
    final loadedB2 = await repository.load('buyer-2');
    final loadedEmpty = await repository.load('buyer-3');

    expect(loadedB1.map((e) => e.productId), ['p1']);
    expect(loadedB2.map((e) => e.productId), ['p2']);
    expect(loadedEmpty, isEmpty);
  });

  test('clear hanya menghapus cache akun terkait (AK-06)', () async {
    await repository.save('buyer-1', [sampleCartItem(productId: 'p1')]);
    await repository.save('buyer-2', [sampleCartItem(productId: 'p2')]);

    await repository.clear('buyer-1');

    expect(await repository.load('buyer-1'), isEmpty);
    expect((await repository.load('buyer-2')).length, 1);
  });
}
