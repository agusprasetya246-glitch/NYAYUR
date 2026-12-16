import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/theme/app_theme.dart';
import 'package:nyayur/core/widgets/skeleton_detail.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';
import 'package:nyayur/features/farmer_products/models/farmer_product.dart';
import 'package:nyayur/features/farmer_products/providers/my_products_provider.dart';
import 'package:nyayur/features/farmer_products/screens/my_product_detail_screen.dart';
import 'package:provider/provider.dart';

import '../../account/fakes/fake_auth_repository.dart';
import '../../account/fakes/fake_profile_repository.dart';
import '../fakes/fake_farmer_product_repository.dart';

void main() {
  late AuthProvider authProvider;
  late FakeFarmerProductRepository repository;
  late MyProductsProvider productsProvider;

  setUp(() async {
    final authRepository = FakeAuthRepository(
      currentUserId: newFarmerProfile.id,
      currentUserEmail: 'petani@contoh.id',
    );
    authProvider = AuthProvider(
      authRepository,
      FakeProfileRepository(newFarmerProfile),
    );
    await authProvider.refreshProfile();
    repository = FakeFarmerProductRepository();
    productsProvider = MyProductsProvider(repository);
  });

  GoRouter testRouter() => GoRouter(
    initialLocation: AppRoutes.myProducts,
    routes: [
      GoRoute(
        path: AppRoutes.myProducts,
        builder: (context, _) => Scaffold(
          body: Column(
            children: [
              const Text('Produk Saya'),
              TextButton(
                onPressed: () => context.push('/my-products/produk-1'),
                child: const Text('Buka produk'),
              ),
            ],
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.myProductDetail,
        builder: (_, state) =>
            MyProductDetailScreen(productId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.productForm,
        builder: (_, state) => Scaffold(
          appBar: AppBar(title: const Text('Form edit')),
          body: Text('Edit ${state.uri.queryParameters['id']}'),
        ),
      ),
    ],
  );

  Widget subject(GoRouter router) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: authProvider),
      ChangeNotifierProvider.value(value: productsProvider),
    ],
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );

  Future<void> openDetail(WidgetTester tester) async {
    final router = testRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(subject(router));
    await tester.tap(find.text('Buka produk'));
    await tester.pumpAndSettle();
  }

  Future<void> reopenDetail(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await openDetail(tester);
  }

  Finder stockField() => find.widgetWithText(TextFormField, 'Jumlah stok');

  Future<void> revealStockField(WidgetTester tester) async {
    await tester.ensureVisible(stockField());
  }

  testWidgets('memuat detail dengan SkeletonDetail', (tester) async {
    repository
      ..detailProduct = _product()
      ..gate = Completer<void>();
    final router = testRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(subject(router));
    await tester.tap(find.text('Buka produk'));
    await tester.pump();
    await tester.pump();
    expect(find.byType(SkeletonDetail), findsOneWidget);

    repository.gate!.complete();
    await tester.pump();
    await tester.pump();
    expect(find.byType(SkeletonDetail), findsNothing);
    expect(find.text('Bayam Organik'), findsOneWidget);
  });

  testWidgets('gagal koneksi menampilkan Coba lagi dan dapat dimuat ulang', (
    tester,
  ) async {
    repository
      ..detailProduct = _product()
      ..error = const SocketException('offline');
    await openDetail(tester);
    expect(find.text('Tidak ada koneksi internet'), findsOneWidget);

    repository.error = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Bayam Organik'), findsOneWidget);
  });

  testWidgets('validasi stok, tombol cepat, dan Simpan stok bekerja', (
    tester,
  ) async {
    repository.detailProduct = _product();
    await openDetail(tester);

    await revealStockField(tester);
    await tester.enterText(stockField(), '10000');
    await tester.ensureVisible(find.text('Simpan stok'));
    await tester.tap(find.text('Simpan stok'));
    await tester.pump();
    expect(find.text('Stok 0–9.999'), findsOneWidget);
    expect(repository.savedStock, isNull);

    await tester.enterText(stockField(), '1.5');
    await tester.tap(find.text('Simpan stok'));
    await tester.pump();
    expect(find.text('Stok harus berupa angka bulat'), findsOneWidget);

    await tester.enterText(stockField(), '0');
    await tester.pump();
    await tester.tap(find.byTooltip('Tambah stok'));
    await tester.pump();
    expect(tester.widget<TextFormField>(stockField()).controller!.text, '1');
    await tester.enterText(stockField(), '0');
    await tester.tap(find.byTooltip('Kurangi stok'));
    await tester.pump();
    expect(tester.widget<TextFormField>(stockField()).controller!.text, '0');

    await tester.enterText(stockField(), '9999');
    await tester.pump();
    await tester.tap(find.byTooltip('Tambah stok'));
    await tester.pump();
    expect(tester.widget<TextFormField>(stockField()).controller!.text, '9999');

    await tester.enterText(stockField(), '12');
    await tester.tap(find.byTooltip('Tambah stok'));
    await tester.pump();
    expect(tester.widget<TextFormField>(stockField()).controller!.text, '13');
    await tester.tap(find.byTooltip('Kurangi stok'));
    await tester.pump();
    expect(tester.widget<TextFormField>(stockField()).controller!.text, '12');
    await tester.tap(find.text('Simpan stok'));
    await tester.pumpAndSettle();
    expect(repository.savedStock, 12);
  });

  testWidgets('Simpan stok terkunci dan menampilkan indikator saat berjalan', (
    tester,
  ) async {
    repository
      ..detailProduct = _product()
      ..actionGate = Completer<void>();
    await openDetail(tester);
    await revealStockField(tester);
    await tester.enterText(stockField(), '7');
    await tester.tap(find.text('Simpan stok'));
    await tester.pump();

    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repository.actionGate!.complete();
    await tester.pumpAndSettle();
    expect(repository.savedStock, 7);
  });

  testWidgets('saklar Aktif kembali ke posisi semula jika gagal', (
    tester,
  ) async {
    repository
      ..detailProduct = _product()
      ..actionError = const SocketException('offline');
    await openDetail(tester);

    await tester.ensureVisible(find.byType(Switch));
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isTrue,
    );
    expect(repository.updatedIsActive, isNull);
    expect(
      find.text('Tidak ada koneksi internet. Perubahan belum disimpan.'),
      findsOneWidget,
    );
  });

  testWidgets('dialog arsip memakai pesan persis dan kembali ke S05', (
    tester,
  ) async {
    repository.detailProduct = _product();
    await openDetail(tester);

    await tester.ensureVisible(find.text('Arsipkan'));
    await tester.tap(find.text('Arsipkan'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Produk tidak akan tampil lagi, tetapi tetap tercatat di riwayat pesanan',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    expect(find.text('Bayam Organik'), findsOneWidget);
    expect(repository.archivedProductIds, isEmpty);

    await tester.ensureVisible(find.text('Arsipkan'));
    await tester.tap(find.text('Arsipkan'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Arsipkan'));
    await tester.pumpAndSettle();
    expect(repository.archivedProductIds, ['produk-1']);
    expect(find.text('Produk Saya'), findsOneWidget);
  });

  testWidgets('menampilkan data produk dan badge Aktif, Nonaktif, atau Habis', (
    tester,
  ) async {
    repository.detailProduct = _product();
    await openDetail(tester);
    expect(find.text('Sayur Daun'), findsOneWidget);
    expect(find.text('Rp2.500/ikat'), findsOneWidget);
    expect(find.text('±500 g'), findsOneWidget);
    expect(find.text('Dipetik pagi hari'), findsOneWidget);
    expect(find.text('Aktif').first, findsOneWidget);

    repository.detailProduct = _product(isActive: false);
    await reopenDetail(tester);
    expect(find.text('Nonaktif'), findsOneWidget);

    repository.detailProduct = _product(stock: 0);
    await reopenDetail(tester);
    expect(find.text('Habis'), findsOneWidget);
  });

  testWidgets('produk terarsip atau tidak ditemukan kembali ke S05', (
    tester,
  ) async {
    await openDetail(tester);

    expect(find.text('Produk Saya'), findsOneWidget);
    expect(
      find.text('Produk sudah diarsipkan atau tidak ditemukan.'),
      findsOneWidget,
    );
  });

  testWidgets('detail aman pada potret, lanskap, dan keyboard terbuka', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    repository.detailProduct = _product();

    for (final (size, keyboard) in const [
      (Size(360, 640), 0.0),
      (Size(640, 360), 0.0),
      (Size(640, 360), 180.0),
    ]) {
      tester.view.physicalSize = size;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await openDetail(tester);
      if (keyboard > 0) {
        await tester.ensureVisible(stockField());
        await tester.tap(stockField());
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets(
    'Edit membuka S06 dengan ID dan memuat ulang detail saat kembali',
    (tester) async {
      repository.detailProduct = _product();
      await openDetail(tester);

      await tester.ensureVisible(find.text('Edit'));
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(find.text('Edit produk-1'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(repository.requestedOffsets, isEmpty);
      expect(find.text('Bayam Organik'), findsOneWidget);
    },
  );
}

FarmerProduct _product({int stock = 4, bool isActive = true}) => FarmerProduct(
  id: 'produk-1',
  farmerId: newFarmerProfile.id,
  categoryId: 1,
  categoryName: 'Sayur Daun',
  name: 'Bayam Organik',
  description: 'Dipetik pagi hari',
  price: 2500,
  unit: ProductUnit.ikat,
  unitNote: '±500 g',
  stock: stock,
  photoPaths: const [],
  photoUrls: const [],
  isActive: isActive,
  createdAt: DateTime.utc(2026),
);
