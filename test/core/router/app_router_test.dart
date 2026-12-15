import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/core/router/app_router.dart';
import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/features/account/screens/account_screen.dart';
import 'package:nyayur/features/catalog/screens/catalog_home_screen.dart';
import 'package:nyayur/features/catalog/screens/farmer_map_screen.dart';
import 'package:nyayur/features/farmer_products/screens/my_products_screen.dart';
import 'package:nyayur/features/farmer_products/screens/pickup_location_screen.dart';
import 'package:nyayur/features/orders/screens/cart_screen.dart';
import 'package:nyayur/features/orders/screens/order_list_screen.dart';

/// Membuka shell [role] di [location] pada layar 360×640, mengetuk setiap tab
/// di [tabs] dan memeriksa screen yang terbuka, lalu memutar ke lanskap.
/// RenderFlex overflow membuat test gagal.
Future<void> expectShell(
  WidgetTester tester,
  UserRole role,
  String location,
  Map<String, Type> tabs,
) async {
  addTearDown(tester.view.reset);
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 640);
  final router = AppRouter.create(role: role);
  addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(routerConfig: router));
  router.go(location);
  await tester.pumpAndSettle();

  expect(find.byType(NavigationDestination), findsNWidgets(tabs.length));
  for (final MapEntry(key: label, value: screen) in tabs.entries) {
    await tester.tap(find.widgetWithText(NavigationDestination, label));
    await tester.pumpAndSettle();
    expect(find.byType(screen), findsOneWidget, reason: label);
  }

  tester.view.physicalSize = const Size(640, 360);
  await tester.pump();
}

void main() {
  testWidgets('shell pembeli menampilkan 5 tab', (tester) async {
    await expectShell(tester, UserRole.buyer, AppRoutes.catalog, {
      'Beranda': CatalogHomeScreen,
      'Peta': FarmerMapScreen,
      'Keranjang': CartScreen,
      'Pesanan': OrderListScreen,
      'Akun': AccountScreen,
    });
  });

  testWidgets('shell petani menampilkan 4 tab', (tester) async {
    await expectShell(tester, UserRole.farmer, AppRoutes.myProducts, {
      'Produk Saya': MyProductsScreen,
      'Pesanan': OrderListScreen,
      'Lokasi': PickupLocationScreen,
      'Akun': AccountScreen,
    });
  });
}
