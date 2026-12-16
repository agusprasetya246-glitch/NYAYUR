import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:nyayur/core/theme/app_spacing.dart';

/// Titik sambung daftar rute modul katalog untuk `AppRouter`.
///
/// S09 (`CatalogHomeScreen`) dipasang sebagai tab di shell T05.
/// Rute placeholder S10 di bawah memakai path sementara dan akan diganti
/// ke konstanta `AppRoutes` serta `ProductDetailScreen` setelah T05/T17 tersedia.
final List<GoRoute> catalogRoutes = [
  GoRoute(
    path: '/catalog/product/:id',
    builder: (context, state) {
      final productId = state.pathParameters['id'] ?? '';
      return _ProductDetailRoutePlaceholder(productId: productId);
    },
  ),
];

class _ProductDetailRoutePlaceholder extends StatelessWidget {
  const _ProductDetailRoutePlaceholder({required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Produk')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Text(
            productId.isEmpty ? 'Detail Produk' : 'Detail Produk ($productId)',
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
