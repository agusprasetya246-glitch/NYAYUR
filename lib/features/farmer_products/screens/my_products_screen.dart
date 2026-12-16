import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/theme/app_spacing.dart';
import 'package:nyayur/core/widgets/empty_view.dart';
import 'package:nyayur/core/widgets/error_view.dart';
import 'package:nyayur/core/widgets/price_text.dart';
import 'package:nyayur/core/widgets/skeleton_list.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';

import '../models/farmer_product.dart';
import '../providers/my_products_provider.dart';

/// S05 Produk Saya: daftar produk petani dan pengelolaan status (PR-05, PR-06).
class MyProductsScreen extends StatefulWidget {
  const MyProductsScreen({super.key});

  @override
  State<MyProductsScreen> createState() => _MyProductsScreenState();
}

class _MyProductsScreenState extends State<MyProductsScreen> {
  String? _farmerId;

  @override
  void initState() {
    super.initState();
    final provider = context.read<MyProductsProvider>();
    _farmerId = context.read<AuthProvider>().profile?.id;
    final farmerId = _farmerId;
    if (farmerId != null) {
      Future.microtask(() => provider.load(farmerId));
    }
  }

  Future<void> _openForm() async {
    await context.push(AppRoutes.productForm);
    await _reloadIfMounted();
  }

  Future<void> _openProduct(String productId) async {
    await context.push(
      AppRoutes.myProductDetail.replaceFirst(':id', productId),
    );
    await _reloadIfMounted();
  }

  Future<void> _reloadIfMounted() async {
    if (!mounted) return;
    final farmerId = _farmerId;
    if (farmerId != null) {
      await context.read<MyProductsProvider>().load(farmerId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Produk Saya')),
      floatingActionButton: FloatingActionButton(
        onPressed: _openForm,
        tooltip: 'Tambah produk',
        child: const Icon(Icons.add),
      ),
      body: Consumer<MyProductsProvider>(
        builder: (context, provider, _) {
          if (provider.loading) return const SkeletonList();
          final error = provider.error;
          if (error != null) {
            return ErrorView(error: error, onRetry: () => _reloadIfMounted());
          }

          final hasPickupLocation = context
              .watch<AuthProvider>()
              .hasPickupLocation;
          final products = provider.filteredProducts;
          return RefreshIndicator(
            onRefresh: _reloadIfMounted,
            child: NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification.metrics.extentAfter < 300 &&
                    provider.hasMore) {
                  unawaited(provider.loadMore());
                }
                return false;
              },
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  if (!hasPickupLocation)
                    SliverToBoxAdapter(
                      child: _PickupLocationBanner(
                        onTap: () => context.go(AppRoutes.pickupLocation),
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: _ProductFilters(
                      selected: provider.filter,
                      onSelected: provider.setFilter,
                    ),
                  ),
                  if (products.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: EmptyView(
                        message: provider.products.isEmpty
                            ? 'Belum ada produk. Tambahkan produk pertamamu.'
                            : 'Tidak ada produk untuk filter ini.',
                        actionLabel: provider.products.isEmpty
                            ? 'Tambah produk'
                            : null,
                        onAction: provider.products.isEmpty ? _openForm : null,
                      ),
                    )
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final product = products[index];
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          child: _FarmerProductTile(
                            product: product,
                            onTap: () => _openProduct(product.id),
                          ),
                        );
                      }, childCount: products.length),
                    ),
                  if (provider.loadingMore)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(AppSpacing.md),
                        child: Center(child: CircularProgressIndicator()),
                      ),
                    ),
                  if (provider.loadMoreError != null)
                    SliverToBoxAdapter(
                      child: Center(
                        child: TextButton(
                          onPressed: provider.loadMore,
                          child: const Text('Gagal memuat. Coba lagi'),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PickupLocationBanner extends StatelessWidget {
  const _PickupLocationBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.all(AppSpacing.sm),
      color: colors.secondaryContainer,
      child: ListTile(
        title: const Text(
          'Produkmu belum tampil di katalog. Isi lokasi pengambilan.',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

class _ProductFilters extends StatelessWidget {
  const _ProductFilters({required this.selected, required this.onSelected});

  final MyProductsFilter selected;
  final ValueChanged<MyProductsFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    const filters = [
      (MyProductsFilter.all, 'Semua'),
      (MyProductsFilter.active, 'Aktif'),
      (MyProductsFilter.inactive, 'Nonaktif'),
      (MyProductsFilter.outOfStock, 'Habis'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: Row(
        children: [
          for (final (filter, label) in filters)
            Padding(
              padding: const EdgeInsets.only(right: AppSpacing.xs),
              child: ChoiceChip(
                label: Text(label),
                selected: selected == filter,
                onSelected: (_) => onSelected(filter),
              ),
            ),
        ],
      ),
    );
  }
}

class _FarmerProductTile extends StatelessWidget {
  const _FarmerProductTile({required this.product, required this.onTap});

  final FarmerProduct product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (label, background, foreground) = !product.isActive
        ? ('Nonaktif', colors.surfaceContainerHighest, colors.onSurfaceVariant)
        : product.stock == 0
        ? ('Habis', colors.errorContainer, colors.onErrorContainer)
        : ('Aktif', colors.primaryContainer, colors.onPrimaryContainer);

    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.all(AppSpacing.sm),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 64,
            height: 64,
            child: product.primaryPhotoUrl == null
                ? ColoredBox(
                    color: colors.surfaceContainerHighest,
                    child: Icon(
                      Icons.eco_outlined,
                      color: colors.onSurfaceVariant,
                    ),
                  )
                : Image.network(
                    product.primaryPhotoUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => ColoredBox(
                      color: colors.surfaceContainerHighest,
                      child: Icon(
                        Icons.eco_outlined,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                product.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            DecoratedBox(
              decoration: ShapeDecoration(
                color: background,
                shape: const StadiumBorder(),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                child: Text(
                  label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: foreground,
                  ),
                ),
              ),
            ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: AppSpacing.xs),
            PriceText(product.price, unit: product.unit),
            Text('Stok: ${product.stock}'),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}
