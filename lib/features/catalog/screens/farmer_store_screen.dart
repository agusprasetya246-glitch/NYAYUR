import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/theme/app_spacing.dart';
import 'package:nyayur/core/utils/whatsapp.dart';
import 'package:nyayur/core/widgets/distance_text.dart';
import 'package:nyayur/core/widgets/empty_view.dart';
import 'package:nyayur/core/widgets/error_view.dart';
import 'package:nyayur/core/widgets/map_preview.dart';
import 'package:nyayur/core/widgets/product_card.dart';
import 'package:nyayur/core/widgets/skeleton_grid.dart';
import 'package:nyayur/features/catalog/models/catalog_product.dart';
import 'package:nyayur/features/catalog/models/farmer_store.dart';
import 'package:nyayur/features/catalog/providers/farmer_store_provider.dart';
import 'package:nyayur/features/catalog/screens/product_detail_screen.dart';

/// Layar S11 Profil Toko Petani untuk melihat informasi petani, lokasi
/// pengambilan, kontak WhatsApp, dan seluruh produk aktif petani.
class FarmerStoreScreen extends StatefulWidget {
  const FarmerStoreScreen({
    super.key,
    this.farmerId = '',
    this.onProductTap,
    this.imageProviderBuilder,
    this.errorTileCallback,
    this.urlLauncher,
  });

  final String farmerId;
  final void Function(CatalogProduct product)? onProductTap;

  /// Alternatif penyedia gambar untuk pengujian tanpa akses jaringan.
  final ImageProvider? Function(String url)? imageProviderBuilder;

  /// Callback error ubin peta `MapPreview` (misalnya untuk pengujian offline).
  final ErrorTileCallBack? errorTileCallback;

  /// Fungsi pembuka URL eksternal (opsional untuk pengujian tombol WhatsApp).
  final Future<bool> Function(Uri uri)? urlLauncher;

  @override
  State<FarmerStoreScreen> createState() => _FarmerStoreScreenState();
}

class _FarmerStoreScreenState extends State<FarmerStoreScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.farmerId.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<FarmerStoreProvider?>()?.load(widget.farmerId);
    });
  }

  @override
  void didUpdateWidget(covariant FarmerStoreScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.farmerId != widget.farmerId && widget.farmerId.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<FarmerStoreProvider?>()?.load(widget.farmerId);
      });
    }
  }

  Future<void> _openWhatsApp(String phone) async {
    final uri = whatsAppStoreUri(phone);
    final launcher =
        widget.urlLauncher ??
        (target) => launchUrl(target, mode: LaunchMode.externalApplication);
    var launched = false;
    try {
      launched = await launcher(uri);
    } on Exception {
      launched = false;
    }
    if (!launched && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka WhatsApp')),
        );
    }
  }

  Future<void> _openProductDetail(
    CatalogProduct product,
    FarmerStoreProvider provider,
  ) async {
    final onProductTap = widget.onProductTap;
    if (onProductTap != null) {
      onProductTap(product);
      return;
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await router.push(
        AppRoutes.productDetail.replaceFirst(':id', product.id),
      );
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ProductDetailScreen(productId: product.id),
        ),
      );
    }
    if (!mounted) return;
    await provider.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FarmerStoreProvider?>();

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Toko Petani')),
      body: _buildBody(context, provider),
    );
  }

  Widget _buildBody(BuildContext context, FarmerStoreProvider? provider) {
    if (widget.farmerId.isEmpty || provider == null) {
      return EmptyView(
        message: 'Toko petani tidak ditemukan',
        actionLabel: 'Kembali',
        onAction: () => Navigator.of(context).maybePop(),
      );
    }

    final isPendingLoad = provider.farmerId != widget.farmerId;
    if (isPendingLoad || (provider.isLoading && provider.store == null)) {
      return const SkeletonGrid();
    }

    if (provider.error != null) {
      return ErrorView(
        error: provider.error!,
        onRetry: () => provider.load(widget.farmerId),
      );
    }

    final store = provider.store;
    if (provider.isNotFound || store == null) {
      return EmptyView(
        message: 'Toko petani tidak ditemukan',
        actionLabel: 'Kembali',
        onAction: () => Navigator.of(context).maybePop(),
      );
    }

    final size = MediaQuery.sizeOf(context);
    final isLandscape = size.width > size.height;

    return RefreshIndicator(
      onRefresh: provider.refresh,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final crossAxisCount = width < 600 ? 2 : (width < 840 ? 3 : 4);

          return CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.sm,
                    AppSpacing.sm,
                    AppSpacing.sm,
                    AppSpacing.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _FarmerHeaderSection(
                        store: store,
                        avatarUrl: provider.avatarUrl,
                        distanceKm: provider.distanceKm,
                        imageProviderBuilder: widget.imageProviderBuilder,
                        onOpenWhatsApp: () => _openWhatsApp(store.phone),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _PickupLocationCard(
                        store: store,
                        mapHeight: isLandscape ? 140 : 180,
                        errorTileCallback: widget.errorTileCallback,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Produk Petani',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              ),
              if (store.products.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                    child: EmptyView(message: 'Petani ini belum punya produk'),
                  ),
                )
              else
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
                      final product = store.products[index];
                      final photoUrl = provider.productPhotoUrl(product.id);
                      final customImage = photoUrl == null
                          ? null
                          : widget.imageProviderBuilder?.call(photoUrl);
                      return ProductCard(
                        name: product.name,
                        price: product.price,
                        unit: product.unit,
                        photoUrl: photoUrl,
                        imageProvider: customImage,
                        stock: product.stock,
                        onTap: () => _openProductDetail(product, provider),
                      );
                    }, childCount: store.products.length),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _FarmerHeaderSection extends StatelessWidget {
  const _FarmerHeaderSection({
    required this.store,
    required this.avatarUrl,
    required this.distanceKm,
    required this.onOpenWhatsApp,
    this.imageProviderBuilder,
  });

  final FarmerStore store;
  final String? avatarUrl;
  final double? distanceKm;
  final VoidCallback onOpenWhatsApp;
  final ImageProvider? Function(String url)? imageProviderBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final trimmedName = store.fullName.trim();
    final initial = trimmedName.isEmpty ? '?' : trimmedName[0].toUpperCase();
    final url = avatarUrl;
    final customAvatar = url == null ? null : imageProviderBuilder?.call(url);
    final ImageProvider? backgroundImage =
        customAvatar ?? (url == null ? null : NetworkImage(url));
    final bio = store.bio?.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: colorScheme.primaryContainer,
              foregroundColor: colorScheme.onPrimaryContainer,
              backgroundImage: backgroundImage,
              onBackgroundImageError: backgroundImage == null
                  ? null
                  : (_, _) {},
              child: backgroundImage == null
                  ? Text(initial, style: theme.textTheme.titleMedium)
                  : null,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    store.fullName,
                    style: theme.textTheme.titleLarge,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (distanceKm != null) ...[
                    const SizedBox(height: 4),
                    DistanceText(distanceKm),
                  ],
                ],
              ),
            ),
          ],
        ),
        if (bio != null && bio.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(bio, style: theme.textTheme.bodyMedium),
        ],
        const SizedBox(height: AppSpacing.sm),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: onOpenWhatsApp,
            icon: const Icon(Icons.chat_outlined),
            label: const Text('Hubungi via WhatsApp'),
          ),
        ),
      ],
    );
  }
}

class _PickupLocationCard extends StatelessWidget {
  const _PickupLocationCard({
    required this.store,
    required this.mapHeight,
    this.errorTileCallback,
  });

  final FarmerStore store;
  final double mapHeight;
  final ErrorTileCallBack? errorTileCallback;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Lokasi Pengambilan', style: theme.textTheme.titleSmall),
            const SizedBox(height: AppSpacing.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.place_outlined,
                  size: 18,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    store.landmark,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.schedule_outlined,
                  size: 18,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    store.openingHours,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            MapPreview(
              position: store.position,
              height: mapHeight,
              errorTileCallback: errorTileCallback ?? _ignoreTileError,
            ),
          ],
        ),
      ),
    );
  }
}

void _ignoreTileError(TileImage tile, Object error, StackTrace? stackTrace) {}
