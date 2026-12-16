import 'package:go_router/go_router.dart';

import 'package:nyayur/core/router/app_routes.dart';

import 'screens/checkout_screen.dart';
import 'screens/order_detail_screen.dart';

/// Rute non-tab Modul 4, digabung di `AppRouter` dan tampil di atas shell.
/// Path diambil dari `AppRoutes`; rute tab dipasang di shell.
final ordersRoutes = <GoRoute>[
  GoRoute(
    path: AppRoutes.checkout,
    builder: (_, _) => const CheckoutScreen(),
  ),
  GoRoute(
    path: AppRoutes.orderDetail,
    builder: (_, state) =>
        OrderDetailScreen(orderId: state.pathParameters['id']),
  ),
];
