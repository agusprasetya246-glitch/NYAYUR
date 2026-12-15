import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/features/account/account_routes.dart';
import 'package:nyayur/features/account/screens/account_screen.dart';
import 'package:nyayur/features/catalog/catalog_routes.dart';
import 'package:nyayur/features/catalog/screens/catalog_home_screen.dart';
import 'package:nyayur/features/catalog/screens/farmer_map_screen.dart';
import 'package:nyayur/features/farmer_products/farmer_products_routes.dart';
import 'package:nyayur/features/farmer_products/screens/my_products_screen.dart';
import 'package:nyayur/features/farmer_products/screens/pickup_location_screen.dart';
import 'package:nyayur/features/orders/orders_routes.dart';
import 'package:nyayur/features/orders/screens/cart_screen.dart';
import 'package:nyayur/features/orders/screens/order_list_screen.dart';

import 'app_routes.dart';

typedef _Tab = ({String path, IconData icon, String label});

/// Tab bottom navigation per peran (ARCHITECTURE 2, Navigasi).
const Map<UserRole, List<_Tab>> _tabs = {
  UserRole.buyer: [
    (path: AppRoutes.catalog, icon: Icons.home_outlined, label: 'Beranda'),
    (path: AppRoutes.farmerMap, icon: Icons.map_outlined, label: 'Peta'),
    (
      path: AppRoutes.cart,
      icon: Icons.shopping_cart_outlined,
      label: 'Keranjang',
    ),
    (
      path: AppRoutes.orders,
      icon: Icons.receipt_long_outlined,
      label: 'Pesanan',
    ),
    (path: AppRoutes.account, icon: Icons.person_outline, label: 'Akun'),
  ],
  UserRole.farmer: [
    (
      path: AppRoutes.myProducts,
      icon: Icons.inventory_2_outlined,
      label: 'Produk Saya',
    ),
    (
      path: AppRoutes.orders,
      icon: Icons.receipt_long_outlined,
      label: 'Pesanan',
    ),
    (
      path: AppRoutes.pickupLocation,
      icon: Icons.location_on_outlined,
      label: 'Lokasi',
    ),
    (path: AppRoutes.account, icon: Icons.person_outline, label: 'Akun'),
  ],
};

/// go_router aplikasi: rute non-tab dari `<modul>_routes.dart` tampil di atas
/// shell, rute tab di dalam shell bottom navigation.
class AppRouter {
  const AppRouter._();

  /// [role] menentukan tab shell.
  static GoRouter create({required UserRole role}) {
    return GoRouter(
      initialLocation: AppRoutes.login,
      routes: [
        ...accountRoutes,
        ...farmerProductsRoutes,
        ...catalogRoutes,
        ...ordersRoutes,
        // ShellRoute biasa: screen tab dibangun ulang setiap kali tabnya
        // dibuka, sehingga datanya dimuat lagi (KR-04, S15; ARCHITECTURE 5.2).
        ShellRoute(
          builder: (_, state, child) => _AppShell(
            tabs: _tabs[role]!,
            location: state.uri.path,
            child: child,
          ),
          routes: [
            _tab(AppRoutes.catalog, const CatalogHomeScreen()),
            _tab(AppRoutes.farmerMap, const FarmerMapScreen()),
            _tab(AppRoutes.cart, const CartScreen()),
            _tab(AppRoutes.orders, const OrderListScreen()),
            _tab(AppRoutes.account, const AccountScreen()),
            _tab(AppRoutes.myProducts, const MyProductsScreen()),
            _tab(AppRoutes.pickupLocation, const PickupLocationScreen()),
          ],
        ),
      ],
    );
  }

  static GoRoute _tab(String path, Widget screen) => GoRoute(
    path: path,
    pageBuilder: (_, _) => NoTransitionPage(child: screen),
  );
}

class _AppShell extends StatelessWidget {
  const _AppShell({
    required this.tabs,
    required this.location,
    required this.child,
  });

  final List<_Tab> tabs;
  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: tabs.indexWhere((tab) => tab.path == location),
        onDestinationSelected: (index) => context.go(tabs[index].path),
        destinations: [
          for (final tab in tabs)
            NavigationDestination(icon: Icon(tab.icon), label: tab.label),
        ],
      ),
    );
  }
}
