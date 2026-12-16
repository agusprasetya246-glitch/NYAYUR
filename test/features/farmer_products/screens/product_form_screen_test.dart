import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:nyayur/core/data/category.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/theme/app_theme.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';
import 'package:nyayur/features/farmer_products/farmer_products_routes.dart';
import 'package:nyayur/features/farmer_products/models/farmer_product.dart';
import 'package:nyayur/features/farmer_products/providers/product_form_provider.dart';
import 'package:provider/provider.dart';

import '../../account/fakes/fake_auth_repository.dart';
import '../../account/fakes/fake_profile_repository.dart';
import '../fakes/fake_category_repository.dart';
import '../fakes/fake_farmer_product_repository.dart';

void main() {
  late AuthProvider auth;
  late FakeFarmerProductRepository productRepository;
  late ProductFormProvider formProvider;

  setUp(() async {
    final authRepository = FakeAuthRepository(
      currentUserId: newFarmerProfile.id,
      currentUserEmail: 'petani@contoh.id',
    );
    auth = AuthProvider(
      authRepository,
      FakeProfileRepository(newFarmerProfile),
    );
    await auth.refreshProfile();
    productRepository = FakeFarmerProductRepository();
    formProvider = ProductFormProvider(
      FakeCategoryRepository([const Category(id: 1, name: 'Sayur Daun')]),
      productRepository,
    );
  });

  GoRouter testRouter() => GoRouter(
    initialLocation: '/form-test',
    routes: [
      GoRoute(
        path: '/form-test',
        builder: (context, _) => Scaffold(
          body: Column(
            children: [
              TextButton(
                onPressed: () => context.push(AppRoutes.productForm),
                child: const Text('Tambah'),
              ),
              TextButton(
                onPressed: () =>
                    context.push('${AppRoutes.productForm}?id=product-1'),
                child: const Text('Edit'),
              ),
            ],
          ),
        ),
      ),
      ...farmerProductsRoutes,
    ],
  );

  Widget subject(GoRouter router) => MultiProvider(
    providers: [
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider.value(value: formProvider),
    ],
    child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
  );

  Future<void> openForm(WidgetTester tester, {bool edit = false}) async {
    final router = testRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(subject(router));
    await tester.tap(find.text(edit ? 'Edit' : 'Tambah'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> fillValidForm(WidgetTester tester) async {
    formProvider.addPhoto(_samplePhoto);
    await tester.pump();
    await tester.enterText(field('Nama produk'), 'Bayam');
    await tester.enterText(field('Harga per satuan (Rp)'), '500');
    await tester.enterText(field('Stok'), '4');
    final category = find.byType(DropdownButtonFormField<int>);
    await tester.ensureVisible(category);
    await tester.tap(category);
    await tester.pump();
    await tester.tap(find.text('Sayur Daun').last);
    await tester.pump();
    final unit = find.byType(DropdownButtonFormField<ProductUnit>);
    await tester.ensureVisible(unit);
    await tester.tap(unit);
    await tester.pump();
    await tester.tap(find.text('kg').last);
    await tester.pump();
  }

  testWidgets('validasi menolak isian di luar batas dan foto kosong', (
    tester,
  ) async {
    await openForm(tester);

    await tester.enterText(field('Nama produk'), 'Ab');
    await tester.enterText(field('Harga per satuan (Rp)'), '50');
    await tester.enterText(field('Stok'), '10000');
    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pump();

    expect(find.text('Nama 3–50 karakter'), findsOneWidget);
    expect(find.text('Kategori wajib dipilih'), findsOneWidget);
    expect(find.text('Harga Rp100–Rp10.000.000'), findsOneWidget);
    expect(find.text('Satuan wajib dipilih'), findsOneWidget);
    expect(find.text('Stok 0–9.999'), findsOneWidget);
    expect(find.text('Tambahkan minimal 1 foto'), findsOneWidget);
    expect(productRepository.savedProductId, isNull);
  });

  testWidgets(
    'produk baru aktif secara default dan tombol terkunci saat simpan',
    (tester) async {
      productRepository.saveGate = Completer<void>();
      await openForm(tester);
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );
      await fillValidForm(tester);
      await tester.tap(find.text('Simpan'));
      await tester.pump();

      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      productRepository.saveGate!.complete();
      await tester.pump();
      await tester.pump();
      expect(productRepository.savedIsNew, isTrue);
      expect(productRepository.savedIsActive, isTrue);
      expect(find.text('Tambah Produk'), findsNothing);
    },
  );

  testWidgets('mode edit memuat data dan gagal simpan tidak menghapus isian', (
    tester,
  ) async {
    productRepository.productToEdit = _product();
    productRepository.saveError = const SocketException('offline');
    await openForm(tester, edit: true);

    expect(find.text('Edit Produk'), findsOneWidget);
    expect(
      tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
      isFalse,
    );
    expect(
      tester.widget<TextFormField>(field('Nama produk')).controller!.text,
      'Bayam Lama',
    );

    formProvider.addPhoto(_samplePhoto);
    await tester.pump();
    await tester.enterText(field('Nama produk'), 'Bayam Baru');
    await tester.ensureVisible(find.text('Simpan'));
    await tester.tap(find.text('Simpan'));
    await tester.pump();
    await tester.pump();

    expect(
      find.text('Tidak ada koneksi internet. Isian tetap tersimpan.'),
      findsOneWidget,
    );
    expect(
      tester.widget<TextFormField>(field('Nama produk')).controller!.text,
      'Bayam Baru',
    );
    expect(formProvider.photos, hasLength(3));
    expect(productRepository.savedIsNew, isNull);
  });

  testWidgets('bertanya sebelum membuang perubahan', (tester) async {
    await openForm(tester);
    await tester.enterText(field('Nama produk'), 'Bayam');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pump();

    expect(find.text('Buang perubahan?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pump();
    expect(find.text('Tambah Produk'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pump();
    await tester.tap(find.text('Buang'));
    await tester.pump();
    expect(find.text('Tambah Produk'), findsNothing);
  });

  testWidgets('form tidak overflow pada potret dan lanskap dengan keyboard', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    for (final (size, keyboard) in const [
      (Size(360, 640), 0.0),
      (Size(640, 360), 0.0),
      (Size(640, 360), 200.0),
    ]) {
      tester.view.physicalSize = size;
      tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
      await openForm(tester);
      if (keyboard > 0) {
        await tester.ensureVisible(field('Nama produk'));
        await tester.tap(field('Nama produk'));
        await tester.pump();
      }
      expect(tester.takeException(), isNull);
    }
  });
}

final Uint8List _samplePhoto = Uint8List.fromList(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR4nGNgYAAAAAMAASsJTYQAAAAASUVORK5CYII=',
  ),
);

FarmerProduct _product() => FarmerProduct(
  id: 'product-1',
  farmerId: newFarmerProfile.id,
  categoryId: 1,
  name: 'Bayam Lama',
  description: null,
  price: 500,
  unit: ProductUnit.kg,
  unitNote: null,
  stock: 4,
  photoPaths: const ['farmer-2/product-1/1.jpg', 'farmer-2/product-1/2.jpg'],
  photoUrls: const ['https://contoh.test/1.jpg', 'https://contoh.test/2.jpg'],
  isActive: false,
  createdAt: DateTime.utc(2026),
);
