import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/data/order_status.dart';
import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/features/orders/providers/order_list_provider.dart';
import 'package:nyayur/features/orders/repositories/order_repository.dart';

import '../fakes/fake_order_repository.dart';

void main() {
  group('OrderRepository.parseOrderSummary', () {
    test('pembeli membaca nama petani dan menjumlahkan quantity item', () {
      final summary = OrderRepository.parseOrderSummary({
        'id': 'o1',
        'code': 'NYR-7K3Q2M',
        'total': 14000,
        'status': 'ready',
        'created_at': '2026-12-15T08:00:00.000Z',
        'farmer': {'full_name': 'Pak Made'},
        'order_items': [
          {'quantity': 2},
          {'quantity': 3},
        ],
      }, UserRole.buyer);

      expect(summary.otherPartyName, 'Pak Made');
      expect(summary.itemCount, 5);
      expect(summary.status, OrderStatus.ready);
      expect(summary.total, 14000);
    });

    test('petani membaca nama pembeli', () {
      final summary = OrderRepository.parseOrderSummary({
        'id': 'o2',
        'code': 'NYR-9P4W8X',
        'total': 9000,
        'status': 'completed',
        'created_at': '2026-12-14T08:00:00.000Z',
        'buyer': {'full_name': 'Ibu Sari'},
        'order_items': [
          {'quantity': 1},
        ],
      }, UserRole.farmer);

      expect(summary.otherPartyName, 'Ibu Sari');
      expect(summary.itemCount, 1);
      expect(summary.status, OrderStatus.completed);
    });
  });

  group('OrderListProvider', () {
    late FakeOrderRepository repo;
    late OrderListProvider provider;

    setUp(() {
      repo = FakeOrderRepository();
      provider = OrderListProvider(repo);
    });

    test('memisahkan tab Aktif dan Riwayat serta mengurutkan dari terbaru', () async {
      final older = sampleOrderSummary(
        id: 'o1',
        code: 'NYR-OLD001',
        createdAt: DateTime(2026, 12, 10, 8),
      );
      final newer = sampleOrderSummary(
        id: 'o2',
        code: 'NYR-NEW002',
        createdAt: DateTime(2026, 12, 15, 8),
      );
      final done = sampleOrderSummary(
        id: 'o3',
        code: 'NYR-DONE03',
        status: OrderStatus.completed,
        createdAt: DateTime(2026, 12, 12, 8),
      );

      repo.activeOrders = [older, newer];
      repo.historyOrders = [done];

      await provider.load(role: UserRole.buyer, activeOnly: true);
      expect(provider.ordersFor(true).map((e) => e.code), [
        'NYR-NEW002',
        'NYR-OLD001',
      ]);
      expect(repo.lastFetchRole, UserRole.buyer);
      expect(repo.lastFetchActiveOnly, isTrue);

      await provider.load(role: UserRole.farmer, activeOnly: false);
      expect(provider.ordersFor(false).map((e) => e.code), ['NYR-DONE03']);
      expect(repo.lastFetchRole, UserRole.farmer);
      expect(repo.lastFetchActiveOnly, isFalse);
    });

    test('paginasi memuat 20 item per halaman lalu loadMore menambah sisa', () async {
      repo.activeOrders = List.generate(
        25,
        (i) => sampleOrderSummary(
          id: 'o$i',
          code: 'NYR-0000${i.toString().padLeft(2, '0')}',
          createdAt: DateTime(2026, 12, 1).add(Duration(hours: i)),
        ),
      );

      await provider.load(role: UserRole.buyer, activeOnly: true);
      expect(provider.ordersFor(true).length, 20);
      expect(provider.hasMore(true), isTrue);
      expect(repo.lastFetchLimit, 20);
      expect(repo.lastFetchOffset, 0);

      await provider.loadMore(role: UserRole.buyer, activeOnly: true);
      expect(provider.ordersFor(true).length, 25);
      expect(provider.hasMore(true), isFalse);
      expect(repo.lastFetchOffset, 20);
    });

    test('error koneksi disimpan di tab terkait dan menghentikan loading', () async {
      repo.fetchOrdersError = const SocketException('offline');

      await provider.load(role: UserRole.buyer, activeOnly: true);

      expect(provider.isLoading(true), isFalse);
      expect(provider.errorFor(true), isA<SocketException>());
      expect(provider.ordersFor(true), isEmpty);
    });
  });
}
