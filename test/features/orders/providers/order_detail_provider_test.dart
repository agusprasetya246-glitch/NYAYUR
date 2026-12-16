import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/data/order_status.dart';
import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/core/utils/validators.dart';
import 'package:nyayur/features/orders/providers/order_detail_provider.dart';
import 'package:nyayur/features/orders/repositories/order_repository.dart';

import '../fakes/fake_cart_repository.dart';
import '../fakes/fake_order_repository.dart';

void main() {
  group('matriks tombol aksi per peran dan status (PS-04, ARCHITECTURE 7.2)', () {
    test('petani', () {
      expect(
        OrderDetailProvider.availableActions(UserRole.farmer, OrderStatus.pending)
            .map((a) => a.label)
            .toList(),
        ['Terima', 'Tolak'],
      );
      expect(
        OrderDetailProvider.availableActions(UserRole.farmer, OrderStatus.accepted)
            .map((a) => a.label)
            .toList(),
        ['Tandai siap diambil', 'Batalkan'],
      );
      expect(
        OrderDetailProvider.availableActions(UserRole.farmer, OrderStatus.ready)
            .map((a) => a.label)
            .toList(),
        ['Tandai selesai', 'Batalkan'],
      );
      for (final terminal in [
        OrderStatus.completed,
        OrderStatus.rejected,
        OrderStatus.cancelled,
      ]) {
        expect(
          OrderDetailProvider.availableActions(UserRole.farmer, terminal),
          isEmpty,
        );
      }
    });

    test('pembeli', () {
      expect(
        OrderDetailProvider.availableActions(UserRole.buyer, OrderStatus.pending)
            .map((a) => a.label)
            .toList(),
        ['Batalkan'],
      );
      for (final status in [
        OrderStatus.accepted,
        OrderStatus.ready,
        OrderStatus.completed,
        OrderStatus.rejected,
        OrderStatus.cancelled,
      ]) {
        expect(
          OrderDetailProvider.availableActions(UserRole.buyer, status),
          isEmpty,
        );
      }
    });
  });

  test('validasi alasan "Lainnya" PS-05 (batas 5–200 karakter)', () {
    expect(validateOtherReason(''), isNotNull);
    expect(validateOtherReason('abcd'), isNotNull);
    expect(validateOtherReason('abcde'), isNull);
    expect(validateOtherReason('a' * 200), isNull);
    expect(validateOtherReason('a' * 201), isNotNull);
  });

  group('OrderDetailProvider', () {
    late FakeOrderRepository repo;
    late OrderDetailProvider provider;

    setUp(() {
      repo = FakeOrderRepository();
      provider = OrderDetailProvider(repo, FakeLocationService());
    });

    test('load dan changeStatus sukses memuat ulang detail', () async {
      await provider.load('o1');
      expect(provider.detail?.order.status, OrderStatus.pending);

      final ok = await provider.changeStatus(
        orderId: 'o1',
        newStatus: OrderStatus.accepted,
      );

      expect(ok, isTrue);
      expect(repo.lastUpdatedStatus, OrderStatus.accepted);
      expect(provider.detail?.order.status, OrderStatus.accepted);
      expect(repo.fetchDetailCallCount, 2);
    });

    test('OrderStatusChangedException menyimpan pesan dan otomatis memuat ulang detail', () async {
      await provider.load('o1');
      repo.updateStatusError = const OrderStatusChangedException();

      final ok = await provider.changeStatus(
        orderId: 'o1',
        newStatus: OrderStatus.accepted,
      );

      expect(ok, isFalse);
      expect(provider.actionMessage, 'Status pesanan sudah berubah');
      expect(repo.fetchDetailCallCount, 2);
    });

    test('gagal jaringan saat ubah status menyimpan pesan koneksi', () async {
      await provider.load('o1');
      repo.updateStatusError = const SocketException('offline');

      final ok = await provider.changeStatus(
        orderId: 'o1',
        newStatus: OrderStatus.cancelled,
        reason: 'Salah pesan',
      );

      expect(ok, isFalse);
      expect(provider.actionMessage, 'Tidak ada koneksi internet');
    });
  });
}
