import 'package:go_router/go_router.dart';

import 'package:nyayur/core/router/app_routes.dart';

import 'screens/farmer_store_screen.dart';
import 'screens/product_detail_screen.dart';

/// Rute non-tab Modul 3, digabung di `AppRouter` dan tampil di atas shell.
/// Path diambil dari `AppRoutes`; rute tab dipasang di shell.
final catalogRoutes = <GoRoute>[
  GoRoute(
    path: AppRoutes.productDetail,
    builder: (_, state) =>
        ProductDetailScreen(productId: state.pathParameters['id'] ?? ''),
  ),
  GoRoute(
    path: AppRoutes.farmerStore,
    builder: (_, state) =>
        FarmerStoreScreen(farmerId: state.pathParameters['id'] ?? ''),
  ),
];
