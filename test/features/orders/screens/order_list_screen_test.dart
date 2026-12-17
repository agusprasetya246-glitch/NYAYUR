import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nyayur/core/data/order_status.dart';
import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/theme/app_theme.dart';
import 'package:nyayur/core/widgets/skeleton_list.dart';
import 'package:nyayur/features/account/models/profile.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';
import 'package:nyayur/features/orders/providers/order_detail_provider.dart';
import 'package:nyayur/features/orders/providers/order_list_provider.dart';
import 'package:nyayur/features/orders/screens/order_detail_screen.dart';
import 'package:nyayur/features/orders/screens/order_list_screen.dart';
import 'package:provider/provider.dart';

import '../../account/fakes/fake_auth_repository.dart';
import '../../account/fakes/fake_profile_repository.dart';
import '../fakes/fake_cart_repository.dart';
import '../fakes/fake_order_repository.dart';

Future<(AuthProvider, FakeOrderRepository, OrderListProvider)> _setup(
  Profile profile, {
  FakeOrderRepository? repo,
}) async {
  final auth = AuthProvider(
    FakeAuthRepository(currentUserId: profile.id),
    FakeProfileRepository(profile),
  );
  await auth.refreshProfile();
  final orderRepo = repo ?? FakeOrderRepository();
  final provider = OrderListProvider(orderRepo);
  return (auth, orderRepo, provider);
}

Widget _wrapRouter(AuthProvider auth, OrderListProvider provider) {
  final router = GoRouter(
    initialLocation: AppRoutes.orders,
    routes: [
      GoRoute(
        path: AppRoutes.orders,
        builder: (_, _) => const OrderListScreen(),
      ),
      GoRoute(
        path: AppRoutes.orderDetail,
        builder: (_, state) =>
            OrderDetailScreen(orderId: state.pathParameters['id']),
      ),
      GoRoute(
        path: AppRoutes.catalog,
        builder: (_, _) => const Scaffold(body: Text('Halaman Beranda')),
      ),
    ],
  );
  return MultiProvider(
    providers: [
      ChangeNotifierProvider<AuthProvider>.value(value: auth),
      ChangeNotifierProvider<OrderListProvider>.value(value: provider),
      ChangeNotifierProvider<OrderDetailProvider>.value(
        value: OrderDetailProvider(
          FakeOrderRepository(),
          FakeLocationService(),
        ),
      ),
    ],
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('menampilkan SkeletonList saat memuat awal', (tester) async {
    final repo = FakeOrderRepository()..fetchOrdersGate = Completer<void>();
    final (auth, _, provider) = await _setup(buyerProfile, repo: repo);

    await tester.pumpWidget(_wrapRouter(auth, provider));
    await tester.pump();

    expect(find.byType(SkeletonList), findsOneWidget);

    repo.fetchOrdersGate!.complete();
    await tester.pump();
  });

  testWidgets('pembeli melihat kartu pesanan di tab Aktif/Riwayat dan tap membuka S16', (tester) async {
    final repo = FakeOrderRepository(
      activeOrders: [
        sampleOrderSummary(
          id: 'order-123',
          code: 'NYR-7K3Q2M',
          otherPartyName: 'Pak Made',
          itemCount: 3,
          total: 15000,
          status: OrderStatus.pending,
        ),
      ],
      historyOrders: [
        sampleOrderSummary(
          id: 'order-456',
          code: 'NYR-9P4W8X',
          otherPartyName: 'Bu Sari',
          itemCount: 1,
          total: 5000,
          status: OrderStatus.completed,
        ),
      ],
    );
    final (auth, _, provider) = await _setup(buyerProfile, repo: repo);

    await tester.pumpWidget(_wrapRouter(auth, provider));
    await tester.pump();
    await tester.pump();

    expect(find.text('NYR-7K3Q2M'), findsOneWidget);
    expect(find.text('Pak Made'), findsOneWidget);
    expect(find.text('Menunggu'), findsOneWidget);
    expect(find.textContaining('3 item'), findsOneWidget);

    // Pindah ke tab Riwayat.
    await tester.tap(find.text('Riwayat'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    await tester.pump();

    expect(find.text('NYR-9P4W8X'), findsOneWidget);
    expect(find.text('Bu Sari'), findsOneWidget);
    expect(find.text('Selesai'), findsOneWidget);

    // Ketuk kartu menuju S16.
    await tester.tap(find.text('NYR-9P4W8X'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final detail = tester.widget<OrderDetailScreen>(
      find.byType(OrderDetailScreen),
    );
    expect(detail.orderId, 'order-456');
  });

  testWidgets('empty state pembeli menampilkan Mulai belanja, petani tidak', (tester) async {
    final (buyerAuth, _, buyerProvider) = await _setup(buyerProfile);
    await tester.pumpWidget(_wrapRouter(buyerAuth, buyerProvider));
    await tester.pump();
    await tester.pump();

    expect(find.text('Belum ada pesanan aktif'), findsOneWidget);
    expect(find.text('Mulai belanja'), findsOneWidget);

    final (farmerAuth, _, farmerProvider) = await _setup(farmerProfile);
    await tester.pumpWidget(_wrapRouter(farmerAuth, farmerProvider));
    await tester.pump();
    await tester.pump();

    expect(find.text('Belum ada pesanan aktif'), findsOneWidget);
    expect(find.text('Mulai belanja'), findsNothing);
  });

  testWidgets('gagal koneksi menampilkan ErrorView dengan tombol Coba lagi', (tester) async {
    final repo = FakeOrderRepository()
      ..fetchOrdersError = const SocketException('offline');
    final (auth, _, provider) = await _setup(buyerProfile, repo: repo);

    await tester.pumpWidget(_wrapRouter(auth, provider));
    await tester.pump();
    await tester.pump();

    expect(find.text('Tidak ada koneksi internet'), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);
  });

  testWidgets('tidak overflow di 360x640 potret dan lanskap', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;

    final repo = FakeOrderRepository(
      activeOrders: [
        sampleOrderSummary(
          code: 'NYR-7K3Q2M',
          otherPartyName: 'Kebun Organik Pak Made Buleleng Utara',
          itemCount: 12,
          total: 245000,
          status: OrderStatus.ready,
        ),
      ],
    );
    final (auth, _, provider) = await _setup(farmerProfile, repo: repo);

    for (final size in const [Size(360, 640), Size(640, 360)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(_wrapRouter(auth, provider));
      await tester.pump();
      await tester.pump();
    }
  });
}
