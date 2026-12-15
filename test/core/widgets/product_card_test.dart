import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/core/theme/app_spacing.dart';
import 'package:nyayur/core/widgets/distance_text.dart';
import 'package:nyayur/core/widgets/price_text.dart';
import 'package:nyayur/core/widgets/product_card.dart';

import 'test_app.dart';

// PNG transparan 1x1 piksel untuk menguji gambar lokal tanpa internet.
final Uint8List _localPngBytes = Uint8List.fromList(const [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

void main() {
  testWidgets('menampilkan isi kartu produk lengkap dengan gambar lokal', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 180,
          child: ProductCard(
            name: 'Bayam Hijau Organik Segar Baru Dipetik Pagi Ini',
            price: 4000,
            unit: ProductUnit.ikat,
            imageProvider: MemoryImage(_localPngBytes),
            farmerName: 'Pak Made',
            distanceKm: 1.4,
            stock: 10,
          ),
        ),
      ),
    );

    final nameText = tester.widget<Text>(
      find.text('Bayam Hijau Organik Segar Baru Dipetik Pagi Ini'),
    );
    expect(nameText.overflow, TextOverflow.ellipsis);
    expect(nameText.maxLines, 2);
    expect(find.byType(PriceText), findsOneWidget);
    expect(find.text('Rp4.000/ikat'), findsOneWidget);
    expect(find.text('Pak Made'), findsOneWidget);
    expect(find.byType(DistanceText), findsOneWidget);
    expect(find.textContaining('1,4 km'), findsOneWidget);
    expect(find.text('Habis'), findsNothing);

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<MemoryImage>());
  });

  testWidgets('kartu tanpa jarak dan tanpa nama petani tetap tampil rapi', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const SizedBox(
          width: 180,
          child: ProductCard(
            name: 'Tomat Merah',
            price: 12000,
            unit: ProductUnit.kg,
            stock: 5,
          ),
        ),
      ),
    );

    expect(find.text('Tomat Merah'), findsOneWidget);
    expect(find.text('Rp12.000/kg'), findsOneWidget);
    expect(find.byIcon(Icons.place_outlined), findsNothing);
    expect(find.byIcon(Icons.eco_outlined), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('menampilkan label Habis saat stok 0', (tester) async {
    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 180,
          child: ProductCard(
            name: 'Cabai Rawit',
            price: 25000,
            unit: ProductUnit.kg,
            imageProvider: MemoryImage(_localPngBytes),
            stock: 0,
          ),
        ),
      ),
    );

    expect(find.text('Habis'), findsOneWidget);
  });

  testWidgets('aksi ketuk memanggil onTap', (tester) async {
    var tapped = 0;

    await tester.pumpWidget(
      testApp(
        SizedBox(
          width: 180,
          child: ProductCard(
            name: 'Kangkung',
            price: 3000,
            unit: ProductUnit.ikat,
            imageProvider: MemoryImage(_localPngBytes),
            onTap: () => tapped++,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(ProductCard));
    expect(tapped, 1);
  });

  testWidgets('responsif di grid 2 kolom potret dan 3–4 kolom lanskap tanpa '
      'overflow', (tester) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;

    final grid = LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GridView.builder(
          padding: const EdgeInsets.all(AppSpacing.sm),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: width < 600 ? 2 : (width < 840 ? 3 : 4),
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 0.7,
          ),
          itemCount: 4,
          itemBuilder: (_, index) => ProductCard(
            name: 'Sayur Segar Pilihan Kebun Lokal Nomor $index',
            price: 15000,
            unit: ProductUnit.pack,
            imageProvider: MemoryImage(_localPngBytes),
            farmerName: 'Kebun Ibu Sari',
            distanceKm: 2.5,
            stock: index == 0 ? 0 : 8,
            onTap: () {},
          ),
        );
      },
    );

    for (final (size, columns) in const [
      (Size(360, 640), 2),
      (Size(640, 360), 3),
      (Size(915, 412), 4),
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(testApp(grid));

      final gridWidget = tester.widget<GridView>(find.byType(GridView));
      final delegate =
          gridWidget.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
      expect(delegate.crossAxisCount, columns, reason: '$size');
    }

    await pumpInEverySize(tester, grid);
  });
}
