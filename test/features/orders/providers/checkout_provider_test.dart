import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/features/orders/models/price_change.dart';
import 'package:nyayur/features/orders/providers/cart_provider.dart';
import 'package:nyayur/features/orders/providers/checkout_provider.dart';
import 'package:nyayur/features/orders/repositories/order_repository.dart';

import '../fakes/fake_cart_repository.dart';
import '../fakes/fake_order_repository.dart';

void main() {
  late FakeCartRepository cartRepo;
  late FakeOrderRepository orderRepo;
  late CartProvider cart;
  late CheckoutProvider checkout;

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  setUp(() async {
    cartRepo = FakeCartRepository(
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
    orderRepo = FakeOrderRepository(
      pickupLocations: {
        'f1': (
          landmark: 'Depan Balai Desa',
          openingHours: 'Setiap hari 07.00-17.00',
        ),
        'f2': (
          landmark: 'Samping Pasar Pagi',
          openingHours: '06.00-12.00',
        ),
      },
    );
    cart = CartProvider(cartRepo, FakeLocationService());
    cart.syncAuth('b1');
    await Future<void>.delayed(Duration.zero);
    checkout = CheckoutProvider(orderRepo, cart);
  });

  test('berhasil checkout membuat pesanan per petani dan menghapus item keranjang (KR-08)', () async {
    await checkout.prepare();
    expect(checkout.farmerCount, 2);
    expect(checkout.totalAmount, 11000);
    expect(checkout.pickupFor('f1')?.landmark, 'Depan Balai Desa');

    checkout.setNote('f1', '  Saya ambil sore  ');
    orderRepo.placeOrderResults.add((
      orders: const [
        (id: 'o1', code: 'NYR-7K3Q2M', farmerId: 'f1', total: 6000),
        (id: 'o2', code: 'NYR-9P4W8X', farmerId: 'f2', total: 5000),
      ],
      changes: const <PriceChange>[],
    ));

    await checkout.submit();

    expect(checkout.hasSuccess, isTrue);
    expect(checkout.placedOrders.map((e) => e.code), [
      'NYR-7K3Q2M',
      'NYR-9P4W8X',
    ]);
    expect(orderRepo.lastNotes, {'f1': 'Saya ambil sore'});
    expect(cart.items, isEmpty);
  });

  test('validasi catatan maksimal 200 karakter menolak submit', () async {
    await checkout.prepare();
    checkout.setNote('f1', 'a' * 201);

    expect(checkout.noteErrorFor('f1'), 'Catatan maksimal 200 karakter');
    await checkout.submit();
    expect(orderRepo.placeOrdersCallCount, 0);
  });

  test('PS-02 perubahan harga/stok memperbarui keranjang lalu continueAfterChanges mengirim ulang', () async {
    await checkout.prepare();

    // Server mendeteksi harga Bayam naik 3000 -> 4000 pada panggilan pertama.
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
        (id: 'o1', code: 'NYR-2A3B4C', farmerId: 'f1', total: 8000),
        (id: 'o2', code: 'NYR-5D6E7F', farmerId: 'f2', total: 5000),
      ],
      changes: const <PriceChange>[],
    ));

    // Simulasi harga baru saat cart.refresh() dipanggil setelah PS-02.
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

    await checkout.submit();

    expect(checkout.hasPendingChanges, isTrue);
    expect(
      checkout.changeMessages.first,
      contains('Harga Bayam berubah dari Rp3.000 menjadi Rp4.000'),
    );
    expect(checkout.totalAmount, 13000);
    expect(cart.items.length, 2);

    await checkout.continueAfterChanges();

    expect(orderRepo.placeOrdersCallCount, 2);
    expect(checkout.hasSuccess, isTrue);
    expect(cart.items, isEmpty);
  });

  test('item tidak tersedia dikeluarkan otomatis saat prepare dan diberi tahu', () async {
    cartRepo.latestProducts.remove('p2');

    await checkout.prepare();

    expect(checkout.removedUnavailableNames, ['Tomat']);
    expect(cart.items.map((e) => e.productId), ['p1']);
    expect(checkout.farmerCount, 1);
  });

  test('gagal koneksi saat submit menampilkan pesan gagal dan keranjang tetap utuh', () async {
    await checkout.prepare();
    orderRepo.placeOrderError = const SocketException('offline');

    await checkout.submit();

    expect(checkout.hasSuccess, isFalse);
    expect(checkout.errorMessage, contains('Tidak ada koneksi internet'));
    expect(cart.items.length, 2);
  });
}
