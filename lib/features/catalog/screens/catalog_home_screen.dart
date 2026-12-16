import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:nyayur/core/config/env.dart';
import 'package:nyayur/core/services/location_status.dart';
import 'package:nyayur/core/theme/app_spacing.dart';
import 'package:nyayur/core/widgets/empty_view.dart';
import 'package:nyayur/core/widgets/error_view.dart';
import 'package:nyayur/core/widgets/product_card.dart';
import 'package:nyayur/core/widgets/skeleton_grid.dart';
import 'package:nyayur/features/catalog/models/catalog_product.dart';
import 'package:nyayur/features/catalog/providers/catalog_provider.dart';

/// Layar Beranda Katalog (S09) untuk pembeli mencari sayur terdekat.
class CatalogHomeScreen extends StatefulWidget {
  const CatalogHomeScreen({super.key, this.onProductTap});

  /// Callback opsional saat kartu produk diketuk (memudahkan integrasi router T05).
  final void Function(CatalogProduct product)? onProductTap;

  @override
  State<CatalogHomeScreen> createState() => _CatalogHomeScreenState();
}

class _CatalogHomeScreenState extends State<CatalogHomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CatalogProvider>().initialize();
    });
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 200) {
      context.read<CatalogProvider>().loadMore();
    }
  }

  void _clearSearchAndFilters() {
    _searchController.clear();
    context.read<CatalogProvider>().clearFilters();
  }

  void _openProductDetail(CatalogProduct product) {
    final onTap = widget.onProductTap;
    if (onTap != null) {
      onTap(product);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ProductDetailPlaceholderScreen(product: product),
      ),
    );
  }

  String? _resolvePhotoUrl(List<String> photoPaths) {
    if (photoPaths.isEmpty) return null;
    final path = photoPaths.first.trim();
    if (path.isEmpty) return null;
    if (path.startsWith('http://') || path.startsWith('https://')) {
      return path;
    }
    if (Env.supabaseUrl.isEmpty) return null;
    return '${Env.supabaseUrl}/storage/v1/object/public/product-photos/$path';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Beranda')),
      body: Consumer<CatalogProvider>(
        builder: (context, provider, _) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.sm,
                  AppSpacing.xs,
                  AppSpacing.sm,
                  AppSpacing.xs,
                ),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onChanged: provider.onSearchChanged,
                  decoration: InputDecoration(
                    hintText: 'Cari sayur...',
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: 10,
                    ),
                    border: const OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                    suffixIcon: provider.searchQuery.isNotEmpty
                        ? IconButton(
                            tooltip: 'Hapus pencarian',
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              _searchController.clear();
                              provider.onSearchChanged('');
                            },
                          )
                        : null,
                  ),
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: provider.refresh,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final crossAxisCount = width < 600
                          ? 2
                          : (width < 840 ? 3 : 4);
                      final headerSlivers = _buildHeaderSlivers(provider);

                      if (provider.isLoading && provider.products.isEmpty) {
                        return CustomScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          slivers: [
                            ...headerSlivers,
                            const SliverFillRemaining(
                              hasScrollBody: true,
                              child: SkeletonGrid(),
                            ),
                          ],
                        );
                      }

                      return CustomScrollView(
                        controller: _scrollController,
                        physics: const AlwaysScrollableScrollPhysics(),
                        slivers: [
                          ...headerSlivers,
                          ..._buildContentSlivers(provider, crossAxisCount),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _buildHeaderSlivers(CatalogProvider provider) {
    return [
      SliverToBoxAdapter(
        child: SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
            itemCount: provider.categories.length + 1,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
            itemBuilder: (context, index) {
              if (index == 0) {
                return ChoiceChip(
                  label: const Text('Semua'),
                  selected: provider.selectedCategoryId == null,
                  onSelected: (_) => provider.selectCategory(null),
                );
              }
              final category = provider.categories[index - 1];
              return ChoiceChip(
                label: Text(category.name),
                selected: provider.selectedCategoryId == category.id,
                onSelected: (_) => provider.selectCategory(category.id),
              );
            },
          ),
        ),
      ),
      if (provider.showLocationBanner)
        SliverToBoxAdapter(
          child: _LocationBanner(
            status: provider.locationStatus!,
            onAction: provider.requestLocationOrOpenSettings,
          ),
        ),
    ];
  }

  List<Widget> _buildContentSlivers(
    CatalogProvider provider,
    int crossAxisCount,
  ) {
    if (provider.error != null && provider.products.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: ErrorView(error: provider.error!, onRetry: provider.refresh),
          ),
        ),
      ];
    }

    if (provider.products.isEmpty) {
      final trimmedQuery = provider.searchQuery.trim();
      final hasFilter =
          trimmedQuery.isNotEmpty || provider.selectedCategoryId != null;
      return [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: hasFilter
                ? EmptyView(
                    icon: Icons.search_off_rounded,
                    message: trimmedQuery.isNotEmpty
                        ? "Tidak ada hasil untuk '$trimmedQuery'"
                        : 'Tidak ada sayur di kategori ini',
                    actionLabel: 'Hapus pencarian dan filter',
                    onAction: _clearSearchAndFilters,
                  )
                : const EmptyView(message: 'Belum ada sayur yang tersedia'),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        sliver: SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 0.7,
          ),
          delegate: SliverChildBuilderDelegate((context, index) {
            final product = provider.products[index];
            return ProductCard(
              name: product.name,
              price: product.price,
              unit: product.unit,
              photoUrl: _resolvePhotoUrl(product.photoPaths),
              farmerName: product.farmerName,
              distanceKm: product.distanceKm,
              stock: product.stock,
              onTap: () => _openProductDetail(product),
            );
          }, childCount: provider.products.length),
        ),
      ),
      if (provider.isLoadingMore)
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(bottom: AppSpacing.md),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
        ),
    ];
  }
}

class _LocationBanner extends StatelessWidget {
  const _LocationBanner({required this.status, required this.onAction});

  final LocationStatus status;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final actionLabel = status == LocationStatus.denied
        ? 'Izinkan'
        : 'Buka Pengaturan';

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
        0,
      ),
      child: Material(
        color: colorScheme.secondaryContainer,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            children: [
              Icon(
                Icons.location_off_outlined,
                color: colorScheme.onSecondaryContainer,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Aktifkan GPS untuk melihat jarak dan petani terdekat',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
              TextButton(onPressed: onAction, child: Text(actionLabel)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Placeholder sementara untuk S10 Detail Produk sebelum router T05 tersedia.
class _ProductDetailPlaceholderScreen extends StatelessWidget {
  const _ProductDetailPlaceholderScreen({required this.product});

  final CatalogProduct product;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Produk')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Text(
            product.name,
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
