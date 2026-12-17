import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/features/account/account_routes.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';
import 'package:nyayur/features/account/screens/account_screen.dart';
import 'package:nyayur/features/catalog/catalog_routes.dart';
import 'package:nyayur/features/catalog/screens/catalog_home_screen.dart';
import 'package:nyayur/features/catalog/screens/farmer_map_screen.dart';
import 'package:nyayur/features/farmer_products/farmer_products_routes.dart';
import 'package:nyayur/features/farmer_products/screens/my_products_screen.dart';
import 'package:nyayur/features/farmer_products/screens/pickup_location_screen.dart';
import 'package:nyayur/features/orders/orders_routes.dart';
import 'package:nyayur/features/orders/providers/cart_provider.dart';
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

/// Screen khusus satu peran; peran lain dialihkan ke berandanya. Screen yang
/// tidak tercantum (S03, S04, S15, S16, Tentang) dipakai kedua peran.
const Map<String, UserRole> _roleOnly = {
  AppRoutes.catalog: UserRole.buyer,
  AppRoutes.productDetail: UserRole.buyer,
  AppRoutes.farmerStore: UserRole.buyer,
  AppRoutes.farmerMap: UserRole.buyer,
  AppRoutes.cart: UserRole.buyer,
  AppRoutes.checkout: UserRole.buyer,
  AppRoutes.myProducts: UserRole.farmer,
  AppRoutes.productForm: UserRole.farmer,
  AppRoutes.myProductDetail: UserRole.farmer,
  AppRoutes.pickupLocation: UserRole.farmer,
};

/// Screen tab per path, dipasang di dalam shell.
const Map<String, Widget> _tabScreens = {
  AppRoutes.catalog: CatalogHomeScreen(),
  AppRoutes.farmerMap: FarmerMapScreen(),
  AppRoutes.cart: CartScreen(),
  AppRoutes.orders: OrderListScreen(),
  AppRoutes.account: AccountScreen(),
  AppRoutes.myProducts: MyProductsScreen(),
  AppRoutes.pickupLocation: PickupLocationScreen(),
};

/// go_router aplikasi: rute non-tab dari `<modul>_routes.dart` tampil di atas
/// shell, rute tab di dalam shell bottom navigation.
class AppRouter {
  const AppRouter._();

  /// Pengalihan dan tab shell mengikuti sesi dan peran di [auth].
  /// [tabScreens] hanya diganti test router, agar tidak bergantung pada
  /// provider modul lain.
  static GoRouter create(
    AuthProvider auth, {
    Map<String, Widget> tabScreens = _tabScreens,
  }) {
    return GoRouter(
      initialLocation: AppRoutes.login,
      refreshListenable: auth,
      redirect: (_, state) => _redirect(auth, state.fullPath),
      routes: [
        ...accountRoutes,
        ...farmerProductsRoutes,
        ...catalogRoutes,
        ...ordersRoutes,
        // ShellRoute biasa: screen tab dibangun ulang setiap kali tabnya
        // dibuka, sehingga datanya dimuat lagi (KR-04, S15; ARCHITECTURE 5.2).
        ShellRoute(
          // Redirect menjamin rute shell hanya terbuka setelah profil dimuat.
          builder: (_, state, child) => _AppShell(
            tabs: _tabs[auth.role]!,
            location: state.uri.path,
            child: child,
          ),
          routes: [
            for (final MapEntry(key: path, value: screen) in tabScreens.entries)
              _tab(path, screen),
          ],
        ),
      ],
    );
  }

  /// Aturan Navigasi (ARCHITECTURE 2). [path] adalah pola rute, misalnya
  /// `/products/:id`, sehingga cocok dengan kunci [_roleOnly].
  static String? _redirect(AuthProvider auth, String? path) {
    final onAuthScreen = path == AppRoutes.login || path == AppRoutes.register;
    if (!auth.isSignedIn) return onAuthScreen ? null : AppRoutes.login;

    final role = auth.role;
    if (role == null) return path == AppRoutes.splash ? null : AppRoutes.splash;

    final home = switch (role) {
      UserRole.buyer => AppRoutes.catalog,
      UserRole.farmer =>
        auth.hasPickupLocation
            ? AppRoutes.myProducts
            : AppRoutes.pickupLocation,
    };
    if (onAuthScreen || path == AppRoutes.splash) return home;
    final owner = _roleOnly[path];
    return owner == null || owner == role ? null : home;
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
            NavigationDestination(
              icon: tab.path == AppRoutes.cart
                  ? _CartTabIcon(tab.icon)
                  : Icon(tab.icon),
              label: tab.label,
            ),
        ],
      ),
    );
  }
}

/// Ikon tab Keranjang dengan jumlah item dari [CartProvider] (ARCHITECTURE
/// 5.3), sama seperti ikon keranjang di S10.
class _CartTabIcon extends StatelessWidget {
  const _CartTabIcon(this.icon);

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final count = context.select<CartProvider, int>((cart) => cart.itemCount);
    return Badge.count(
      count: count,
      isLabelVisible: count > 0,
      child: Icon(icon),
    );
  }
}
