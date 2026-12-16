import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:latlong2/latlong.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/features/orders/providers/cart_provider.dart';

import '../fakes/fake_cart_repository.dart';

void main() {
  late FakeCartRepository repository;
  late FakeLocationService location;
  late CartProvider cart;

  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  setUp(() {
    repository = FakeCartRepository();
    location = FakeLocationService(position: const LatLng(-8.112, 115.088));
    cart = CartProvider(repository, location);
  });

  group('AK-06 syncAuth', () {
    test('login memuat keranjang akun dan logout menghapus cache akun', () async {
      repository.storage['b1'] = [sampleCartItem(productId: 'p1', quantity: 2)];
      repository.storage['b2'] = [sampleCartItem(productId: 'p2', quantity: 1)];

      cart.syncAuth('b1');
      await Future<void>.delayed(Duration.zero);
      expect(cart.itemCount, 2);
      expect(cart.quantityOf('p1'), 2);

      // Logout menghapus cache b1.
      cart.syncAuth(null);
      await Future<void>.delayed(Duration.zero);
      expect(cart.items, isEmpty);
      expect(repository.clearedUsers, ['b1']);

      // Login b2 memuat keranjang b2 sendiri.
      cart.syncAuth('b2');
      await Future<void>.delayed(Duration.zero);
      expect(cart.itemCount, 1);
      expect(cart.quantityOf('p2'), 1);

      // Login kembali b1: keranjang kosong karena cache sudah dihapus saat logout.
      cart.syncAuth(null);
      await Future<void>.delayed(Duration.zero);
      cart.syncAuth('b1');
      await Future<void>.delayed(Duration.zero);
      expect(cart.items, isEmpty);
    });
  });

  group('KR-03 addItem, updateQuantity, remove', () {
    setUp(() async {
      cart.syncAuth('b1');
      await Future<void>.delayed(Duration.zero);
    });

    test('menambah produk baru dan menggabungkan produk sama dibatasi stok', () async {
      expect(await cart.addItem(sampleCartItem(quantity: 2, stock: 5)), isNull);
      expect(cart.itemCount, 2);
      expect(cart.quantityOf('p1'), 2);

      // Tambah 4 lagi, dibatasi ke stok 5.
      expect(await cart.addItem(sampleCartItem(quantity: 4, stock: 5)), isNull);
      expect(cart.quantityOf('p1'), 5);

      // Sudah mencapai stok → pesan sesuai S10.
      expect(
        await cart.addItem(sampleCartItem(quantity: 1, stock: 5)),
        CartProvider.maxStockMessage,
      );
      expect(cart.quantityOf('p1'), 5);
    });

    test('produk stok 0 ditolak', () async {
      expect(
        await cart.addItem(sampleCartItem(stock: 0)),
        CartProvider.outOfStockMessage,
      );
      expect(cart.isEmpty, isTrue);
    });

    test('updateQuantity dibatasi 1..stock dan totalAmount akurat', () async {
      await cart.addItem(sampleCartItem(productId: 'p1', price: 3000, quantity: 2, stock: 4));

      await cart.updateQuantity('p1', 10);
      expect(cart.quantityOf('p1'), 4);
      expect(cart.totalAmount, 12000);

      await cart.updateQuantity('p1', 0);
      expect(cart.quantityOf('p1'), 1);
      expect(cart.totalAmount, 3000);
    });
  });

  group('KR-05 dan KR-06 refresh', () {
    setUp(() async {
      repository.storage['b1'] = [
        sampleCartItem(productId: 'p1', price: 3000, quantity: 3, stock: 5),
        sampleCartItem(productId: 'p2', price: 5000, quantity: 2, stock: 4),
        sampleCartItem(productId: 'p3', price: 2000, quantity: 1, stock: 3),
        sampleCartItem(productId: 'p4', price: 6000, quantity: 1, stock: 2),
      ];
      cart.syncAuth('b1');
      await Future<void>.delayed(Duration.zero);
    });

    test('menerapkan harga berubah, stok turun, stok 0, dan tidak tersedia; totalAmount hanya canCheckout', () async {
      repository.latestProducts = {
        // Harga berubah & stok turun di bawah quantity (3 -> 2)
        'p1': (
          name: 'Bayam Hijau',
          photoUrl: null,
          price: 4000,
          unit: ProductUnit.ikat,
          stock: 2,
          farmerId: 'f1',
          farmerName: 'Pak Made',
          farmerLat: -8.112,
          farmerLng: 115.088,
        ),
        // Normal
        'p2': (
          name: 'Wortel',
          photoUrl: null,
          price: 5000,
          unit: ProductUnit.ikat,
          stock: 4,
          farmerId: 'f1',
          farmerName: 'Pak Made',
          farmerLat: -8.112,
          farmerLng: 115.088,
        ),
        // Stok 0 (Habis)
        'p3': (
          name: 'Cabai Rawit',
          photoUrl: null,
          price: 2000,
          unit: ProductUnit.ikat,
          stock: 0,
          farmerId: 'f1',
          farmerName: 'Pak Made',
          farmerLat: -8.112,
          farmerLng: 115.088,
        ),
        // p4 tidak dikembalikan server -> Tidak tersedia
      };

      await cart.refresh();

      final p1 = cart.items.firstWhere((e) => e.productId == 'p1');
      final p2 = cart.items.firstWhere((e) => e.productId == 'p2');
      final p3 = cart.items.firstWhere((e) => e.productId == 'p3');
      final p4 = cart.items.firstWhere((e) => e.productId == 'p4');

      expect(p1.price, 4000);
      expect(p1.priceUpdated, isTrue);
      expect(p1.quantity, 2);
      expect(p1.stockNotice, 'Stok tinggal 2');
      expect(p1.canCheckout, isTrue);

      expect(p2.canCheckout, isTrue);

      expect(p3.isOutOfStock, isTrue);
      expect(p3.canCheckout, isFalse);

      expect(p4.isUnavailable, isTrue);
      expect(p4.canCheckout, isFalse);

      // totalAmount hanya menghitung p1 (4000 * 2) + p2 (5000 * 2) = 18000.
      expect(cart.totalAmount, 18000);
      expect(cart.hasUnavailableItems, isTrue);
      expect(cart.canCheckout, isTrue);

      await cart.removeUnavailableItems();
      expect(cart.items.any((e) => e.productId == 'p4'), isFalse);
      expect(cart.hasUnavailableItems, isFalse);
    });

    test('gagal refresh mempertahankan data tersimpan, mencatat waktu, dan menonaktifkan checkout', () async {
      repository.fetchError = const SocketException('offline');

      await cart.refresh();

      expect(cart.refreshFailed, isTrue);
      expect(cart.canCheckout, isFalse);
      expect(cart.items.length, 4);
      expect(cart.lastSyncedLabel, isNotNull);
    });
  });
}
