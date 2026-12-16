import 'package:go_router/go_router.dart';

import 'package:nyayur/core/router/app_routes.dart';

import 'screens/my_product_detail_screen.dart';
import 'screens/product_form_screen.dart';

/// Rute non-tab Modul 2, digabung di `AppRouter` dan tampil di atas shell.
final farmerProductsRoutes = <GoRoute>[
  GoRoute(
    path: AppRoutes.productForm,
    builder: (_, state) =>
        ProductFormScreen(productId: state.uri.queryParameters['id']),
  ),
  GoRoute(
    path: AppRoutes.myProductDetail,
    builder: (_, state) =>
        MyProductDetailScreen(productId: state.pathParameters['id']!),
  ),
];
