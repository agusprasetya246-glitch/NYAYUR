import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/theme/app_theme.dart';
import 'package:nyayur/core/widgets/skeleton_list.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';
import 'package:nyayur/features/farmer_products/farmer_products_routes.dart';
import 'package:nyayur/features/farmer_products/models/farmer_product.dart';
import 'package:nyayur/features/farmer_products/providers/my_products_provider.dart';
import 'package:nyayur/features/farmer_products/providers/product_form_provider.dart';
import 'package:nyayur/features/farmer_products/screens/my_product_detail_screen.dart';
import 'package:nyayur/features/farmer_products/screens/my_products_screen.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/test_app.dart';
import '../../account/fakes/fake_auth_repository.dart';
import '../../account/fakes/fake_profile_repository.dart';
import '../fakes/fake_category_repository.dart';
import '../fakes/fake_farmer_product_repository.dart';

void main() {
  late FakeAuthRepository authRepository;
  late FakeProfileRepository profileRepository;
  late AuthProvider authProvider;
  late FakeFarmerProductRepository repository;
  late MyProductsProvider productsProvider;
  late ProductFormProvider productFormProvider;

  setUp(() async {
    authRepository = FakeAuthRepository(
      currentUserId: newFarmerProfile.id,
      currentUserEmail: 'petani@contoh.id',
    );
    profileRepository = FakeProfileRepository(newFarmerProfile);
    authProvider = AuthProvider(authRepository, profileRepository);
    await authProvider.refreshProfile();
    repository = FakeFarmerProductRepository();
    productsProvider = MyProductsProvider(repository);
    productFormProvider = ProductFormProvider(
      FakeCategoryRepository(),
      repository,
    );
  });

  Widget buildSubject() => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: authProvider),
      ChangeNotifierProvider.value(value: productsProvider),
    ],
    child: testApp(const MyProductsScreen()),
  );

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(buildSubject());
    await tester.pump();
    await tester.pump();
  }

  GoRouter testRouter() => GoRouter(
    initialLocation: AppRoutes.myProducts,
    routes: [
      GoRoute(
        path: AppRoutes.myProducts,
        builder: (_, _) => const MyProductsScreen(),
      ),
      ...farmerProductsRoutes,
    ],
  );

  Widget routedSubject(GoRouter router) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: authProvider),
      ChangeNotifierProvider.value(value: productsProvider),
      ChangeNotifierProvider.value(value: productFormProvider),
    ],
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );

  testWidgets('memuat menampilkan SkeletonList sampai data diterima', (
    tester,
  ) async {
    repository.gate = Completer<void>();
    await tester.pumpWidget(buildSubject());
    await tester.pump();
    expect(find.byType(SkeletonList), findsOneWidget);

    repository.gate!.complete();
    await tester.pump();
    expect(find.byType(SkeletonList), findsNothing);
  });

  testWidgets('kosong menampilkan pesan dan banner lokasi ke S08', (
    tester,
  ) async {
    await pumpScreen(tester);

    expect(
      find.text('Belum ada produk. Tambahkan produk pertamamu.'),
      findsOneWidget,
    );
    expect(
      find.text('Produkmu belum tampil di katalog. Isi lokasi pengambilan.'),
      findsOneWidget,
    );
  });

  testWidgets('gagal koneksi menampilkan Coba lagi dan memuat ulang', (
    tester,
  ) async {
    repository.error = const SocketException('offline');
    await pumpScreen(tester);
    expect(find.text('Tidak ada koneksi internet'), findsOneWidget);

    repository.error = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pump();
    await tester.pump();
    expect(
      find.text('Belum ada produk. Tambahkan produk pertamamu.'),
      findsOneWidget,
    );
    expect(repository.requestedOffsets, [0, 0]);
  });

  testWidgets('chip filter menampilkan produk sesuai status', (tester) async {
    repository.products = [
      testProduct('Bayam Aktif'),
      testProduct('Kangkung Nonaktif', isActive: false),
      testProduct('Sawi Habis', stock: 0),
    ];
    await pumpScreen(tester);
    expect(find.text('Bayam Aktif'), findsOneWidget);
    expect(find.text('Kangkung Nonaktif'), findsOneWidget);
    expect(find.text('Sawi Habis'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Aktif'));
    await tester.pump();
    expect(find.text('Bayam Aktif'), findsOneWidget);
    expect(find.text('Sawi Habis'), findsOneWidget);
    expect(find.text('Kangkung Nonaktif'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Nonaktif'));
    await tester.pump();
    expect(find.text('Kangkung Nonaktif'), findsOneWidget);
    expect(find.text('Bayam Aktif'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Habis'));
    await tester.pump();
    expect(find.text('Sawi Habis'), findsOneWidget);
    expect(find.text('Kangkung Nonaktif'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Semua'));
    await tester.pump();
    expect(find.text('Bayam Aktif'), findsOneWidget);
    expect(find.text('Kangkung Nonaktif'), findsOneWidget);
    expect(find.text('Sawi Habis'), findsOneWidget);
  });

  testWidgets('kartu tidak overflow pada potret dan lanskap', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    repository.products = [
      testProduct(
        'Sayur dengan nama yang cukup panjang untuk memastikan kartu tetap muat',
      ),
    ];

    for (final size in [const Size(360, 640), const Size(640, 360)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(buildSubject());
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('scroll memuat 20 produk berikutnya', (tester) async {
    repository.products = List.generate(
      21,
      (index) => testProduct('Produk $index'),
    );
    await pumpScreen(tester);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2400));
    await tester.pump();
    await tester.pump();

    expect(repository.requestedOffsets, [0, 20]);
    expect(productsProvider.products, hasLength(21));
  });

  testWidgets('kembali dari S06 memuat ulang S05', (tester) async {
    final router = testRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(routedSubject(router));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.byTooltip('Tambah produk'));
    await tester.pumpAndSettle();
    expect(find.text('Tambah Produk'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(repository.requestedOffsets, [0, 0]);
  });

  testWidgets('kembali dari S07 memuat ulang S05 dengan parameter ID', (
    tester,
  ) async {
    repository.products = [testProduct('produk-1')];
    final router = testRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(routedSubject(router));
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text('produk-1'));
    await tester.pumpAndSettle();
    expect(find.text('Detail Produk Saya'), findsOneWidget);
    expect(
      tester
          .widget<MyProductDetailScreen>(find.byType(MyProductDetailScreen))
          .productId,
      'produk-1',
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(repository.requestedOffsets, [0, 0]);
  });
}

FarmerProduct testProduct(String id, {int stock = 4, bool isActive = true}) {
  return FarmerProduct(
    id: id,
    farmerId: 'farmer-2',
    categoryId: 1,
    name: id,
    description: null,
    price: 2000,
    unit: ProductUnit.ikat,
    unitNote: null,
    stock: stock,
    photoPaths: const [],
    photoUrls: const [],
    isActive: isActive,
    createdAt: DateTime.utc(2026),
  );
}
