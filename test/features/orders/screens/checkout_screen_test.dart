import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/core/theme/app_theme.dart';
import 'package:nyayur/features/orders/models/price_change.dart';
import 'package:nyayur/features/orders/providers/cart_provider.dart';
import 'package:nyayur/features/orders/providers/checkout_provider.dart';
import 'package:nyayur/features/orders/repositories/order_repository.dart';
import 'package:nyayur/features/orders/screens/checkout_screen.dart';
import 'package:provider/provider.dart';

import '../fakes/fake_cart_repository.dart';
import '../fakes/fake_order_repository.dart';

Widget _wrap(CartProvider cart, CheckoutProvider checkout) => MultiProvider(
  providers: [
    ChangeNotifierProvider<CartProvider>.value(value: cart),
    ChangeNotifierProvider<CheckoutProvider>.value(value: checkout),
  ],
  child: MaterialApp(theme: AppTheme.light, home: const CheckoutScreen()),
);

Future<(FakeCartRepository, FakeOrderRepository, CartProvider, CheckoutProvider)>
_buildState(WidgetTester tester) async {
  final cartRepo = FakeCartRepository(
    initialStorage: {
      'b1': [
        sampleCartItem(
          productId: 'p1',
          name: 'Bayam',
          price: 3000,
          quantity: 2,
          stock: 5,
          farmerId: 'f1',
          farmerName: 'Pak Made',
        ),
        sampleCartItem(
          productId: 'p2',
          name: 'Tomat',
          price: 5000,
          quantity: 1,
          stock: 4,
          farmerId: 'f2',
          farmerName: 'Bu Sari',
        ),
      ],
    },
    latestProducts: {
      'p1': (
        name: 'Bayam',
        photoUrl: null,
        price: 3000,
        unit: ProductUnit.ikat,
        stock: 5,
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
        stock: 4,
        farmerId: 'f2',
        farmerName: 'Bu Sari',
        farmerLat: -8.120,
        farmerLng: 115.095,
      ),
    },
  );
  final orderRepo = FakeOrderRepository(
    pickupLocations: {
      'f1': (
        landmark: 'Depan Balai Desa',
        openingHours: 'Setiap hari 07.00-17.00',
      ),
      'f2': (landmark: 'Samping Pasar Pagi', openingHours: '06.00-12.00'),
    },
  );
  final cart = CartProvider(cartRepo, FakeLocationService());
  cart.syncAuth('b1');
  await tester.pump();
  final checkout = CheckoutProvider(orderRepo, cart);
  return (cartRepo, orderRepo, cart, checkout);
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('menampilkan kelompok petani, patokan, jam operasional, dan keterangan checkout', (tester) async {
    final (_, _, cart, checkout) = await _buildState(tester);

    await tester.pumpWidget(_wrap(cart, checkout));
    await tester.pump();
    await tester.pump();

    expect(find.text('Pak Made'), findsOneWidget);
    expect(find.text('Bu Sari'), findsOneWidget);
    expect(find.textContaining('Depan Balai Desa'), findsOneWidget);
    expect(find.textContaining('Samping Pasar Pagi'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Buat Pesanan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Akan dibuat 2 pesanan terpisah, satu untuk setiap petani'),
      findsOneWidget,
    );
    expect(find.text('Pembayaran tunai saat mengambil'), findsOneWidget);
  });

  testWidgets('menampilkan pesan error di bawah field jika catatan lebih dari 200 karakter', (tester) async {
    final (_, _, cart, checkout) = await _buildState(tester);

    await tester.pumpWidget(_wrap(cart, checkout));
    await tester.pump();
    await tester.pump();

    await tester.enterText(find.byType(TextFormField).first, 'a' * 201);
    await tester.pump();

    expect(find.text('Catatan maksimal 200 karakter'), findsOneWidget);
  });

  testWidgets('menampilkan dialog PS-02 lalu ringkasan kode NYR setelah Lanjutkan', (tester) async {
    final (cartRepo, orderRepo, cart, checkout) = await _buildState(tester);
    orderRepo.placeOrderResults.add((
      orders: const <PlacedOrder>[],
      changes: const [
        PriceChange(
          productId: 'p1',
          name: 'Bayam',
          price: 4000,
          stock: 5,
          available: true,
        ),
      ],
    ));
    orderRepo.placeOrderResults.add((
      orders: const [
        (id: 'o1', code: 'NYR-7K3Q2M', farmerId: 'f1', total: 8000),
        (id: 'o2', code: 'NYR-9P4W8X', farmerId: 'f2', total: 5000),
      ],
      changes: const <PriceChange>[],
    ));

    await tester.pumpWidget(_wrap(cart, checkout));
    await tester.pump();
    await tester.pump();

    cartRepo.latestProducts = {
      ...cartRepo.latestProducts,
      'p1': (
        name: 'Bayam',
        photoUrl: null,
        price: 4000,
        unit: ProductUnit.ikat,
        stock: 5,
        farmerId: 'f1',
        farmerName: 'Pak Made',
        farmerLat: -8.112,
        farmerLng: 115.088,
      ),
    };

    await tester.scrollUntilVisible(
      find.text('Buat Pesanan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Buat Pesanan'));
    await tester.pump();
    await tester.tap(find.text('Buat Pesanan'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Perubahan Harga atau Stok'), findsOneWidget);
    expect(find.textContaining('Total baru Rp13.000.'), findsOneWidget);
    expect(find.text('Kembali ke Keranjang'), findsOneWidget);

    await tester.tap(find.text('Lanjutkan'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Pesanan Berhasil Dibuat'), findsOneWidget);
    expect(find.text('NYR-7K3Q2M'), findsOneWidget);
    expect(find.text('NYR-9P4W8X'), findsOneWidget);
    expect(find.text('Lihat Pesanan'), findsOneWidget);
  });

  testWidgets('tidak overflow di 360x640 potret, lanskap, dan keyboard terbuka', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    final (_, _, cart, checkout) = await _buildState(tester);

    for (final (size, keyboard) in const [
      (Size(360, 640), 0.0),
      (Size(640, 360), 0.0),
      (Size(640, 360), 200.0),
    ]) {
      tester.view.physicalSize = size;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await tester.pumpWidget(_wrap(cart, checkout));
      await tester.pump();
      await tester.pump();
    }
  });
}
