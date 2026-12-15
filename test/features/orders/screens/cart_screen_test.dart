import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:latlong2/latlong.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/core/theme/app_theme.dart';
import 'package:nyayur/features/orders/providers/cart_provider.dart';
import 'package:nyayur/features/orders/screens/cart_screen.dart';
import 'package:provider/provider.dart';

import '../fakes/fake_cart_repository.dart';

Widget _wrap(CartProvider cart) => ChangeNotifierProvider<CartProvider>.value(
  value: cart,
  child: MaterialApp(theme: AppTheme.light, home: const CartScreen()),
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('menampilkan kondisi kosong dengan tombol Mulai belanja', (tester) async {
    final repo = FakeCartRepository();
    final cart = CartProvider(repo, FakeLocationService());
    cart.syncAuth('b1');
    await tester.pump();

    await tester.pumpWidget(_wrap(cart));
    await tester.pump();

    expect(find.text('Keranjang masih kosong'), findsOneWidget);
    expect(find.text('Mulai belanja'), findsOneWidget);
  });

  testWidgets('menampilkan indikator saat menyegarkan dengan data tersimpan tetap tampil', (tester) async {
    final repo = FakeCartRepository(
      initialStorage: {
        'b1': [sampleCartItem(productId: 'p1', name: 'Bayam Segar')],
      },
    )..fetchGate = Completer<void>();

    final cart = CartProvider(repo, FakeLocationService());
    cart.syncAuth('b1');
    await tester.pump();

    await tester.pumpWidget(_wrap(cart));
    await tester.pump();

    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('Bayam Segar'), findsOneWidget);

    repo.fetchGate!.complete();
    await tester.pump();
  });

  testWidgets('mengelompokkan per petani, menampilkan label KR-05, dan total hanya item canCheckout', (tester) async {
    final repo = FakeCartRepository(
      initialStorage: {
        'b1': [
          sampleCartItem(
            productId: 'p1',
            name: 'Bayam',
            price: 3000,
            quantity: 3,
            stock: 5,
            farmerId: 'f1',
            farmerName: 'Pak Made',
          ),
          sampleCartItem(
            productId: 'p2',
            name: 'Tomat',
            price: 5000,
            quantity: 1,
            stock: 0,
            farmerId: 'f2',
            farmerName: 'Bu Sari',
          ),
          sampleCartItem(
            productId: 'p3',
            name: 'Buncis Lama',
            price: 4000,
            quantity: 1,
            stock: 2,
            farmerId: 'f2',
            farmerName: 'Bu Sari',
          ),
        ],
      },
      latestProducts: {
        'p1': (
          name: 'Bayam',
          photoUrl: null,
          price: 4000,
          unit: ProductUnit.ikat,
          stock: 2,
          farmerId: 'f1',
          farmerName: 'Pak Made',
          farmerLat: -8.112,
          farmerLng: 115.088,
        ),
        'p2': (
          name: 'Tomat',
          photoUrl: null,
          price: 5000,
          unit: ProductUnit.kg,
          stock: 0,
          farmerId: 'f2',
          farmerName: 'Bu Sari',
          farmerLat: -8.120,
          farmerLng: 115.095,
        ),
      },
    );

    final cart = CartProvider(
      repo,
      FakeLocationService(position: const LatLng(-8.112, 115.088)),
    );
    cart.syncAuth('b1');
    await tester.pump();

    await tester.pumpWidget(_wrap(cart));
    await tester.pump();
    await tester.pump();

    expect(find.text('Pak Made'), findsOneWidget);
    expect(find.text('Bu Sari'), findsOneWidget);
    expect(find.text('Harga diperbarui'), findsOneWidget);
    expect(find.text('Stok tinggal 2'), findsOneWidget);
    expect(find.text('Habis'), findsOneWidget);
    expect(find.text('Tidak tersedia'), findsOneWidget);
    expect(find.text('Hapus semua yang tidak tersedia'), findsOneWidget);
    // Hanya Bayam (4000 * 2 = Rp8.000) yang dihitung di Total.
    expect(cart.totalAmount, 8000);
  });

  testWidgets('gagal menyegarkan menampilkan Harga per dan menonaktifkan Checkout (KR-06)', (tester) async {
    final repo = FakeCartRepository(
      initialStorage: {
        'b1': [sampleCartItem(productId: 'p1', name: 'Bayam Segar')],
      },
    )..fetchError = const SocketException('offline');

    final cart = CartProvider(repo, FakeLocationService());
    cart.syncAuth('b1');
    await tester.pump();

    await tester.pumpWidget(_wrap(cart));
    await tester.pump();
    await tester.pump();

    expect(find.textContaining('Harga per '), findsOneWidget);
    expect(find.text('Butuh koneksi internet untuk checkout'), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Checkout'),
    );
    expect(button.onPressed, isNull);
  });

  testWidgets('tidak overflow di 360x640 potret, lanskap, dan keyboard terbuka', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;

    final repo = FakeCartRepository(
      initialStorage: {
        'b1': [
          sampleCartItem(
            productId: 'p1',
            name: 'Sayur Bayam Hijau Organik Segar Petikan Pagi',
            farmerName: 'Kebun Organik Pak Made Buleleng Utara',
          ),
        ],
      },
    )..fetchError = const SocketException('offline');

    final cart = CartProvider(repo, FakeLocationService());
    cart.syncAuth('b1');
    await tester.pump();

    for (final (size, keyboard) in const [
      (Size(360, 640), 0.0),
      (Size(640, 360), 0.0),
      (Size(640, 360), 200.0),
    ]) {
      tester.view.physicalSize = size;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await tester.pumpWidget(_wrap(cart));
      await tester.pump();
    }
  });
}
