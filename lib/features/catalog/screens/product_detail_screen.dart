import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/theme/app_spacing.dart';
import 'package:nyayur/core/widgets/distance_text.dart';
import 'package:nyayur/core/widgets/empty_view.dart';
import 'package:nyayur/core/widgets/error_view.dart';
import 'package:nyayur/core/widgets/price_text.dart';
import 'package:nyayur/core/widgets/skeleton_detail.dart';
import 'package:nyayur/features/catalog/models/catalog_product.dart';
import 'package:nyayur/features/catalog/providers/product_detail_provider.dart';
import 'package:nyayur/features/catalog/screens/farmer_store_screen.dart';
import 'package:nyayur/features/orders/providers/cart_provider.dart';

/// Layar S10 Detail Produk untuk melihat detail, stok, petani, dan menambah
/// produk ke keranjang.
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({
    super.key,
    this.productId = '',
    this.onOpenFarmerStore,
    this.onOpenCart,
    this.imageProviderBuilder,
  });

  final String productId;
  final void Function(String farmerId)? onOpenFarmerStore;
  final VoidCallback? onOpenCart;

  /// Alternatif penyedia gambar untuk pengujian tanpa akses jaringan.
  final ImageProvider? Function(String url)? imageProviderBuilder;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    if (widget.productId.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProductDetailProvider>().load(widget.productId);
    });
  }

  @override
  void didUpdateWidget(covariant ProductDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.productId != widget.productId &&
        widget.productId.isNotEmpty) {
      _currentPage = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<ProductDetailProvider>().load(widget.productId);
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _openCart() {
    if (!mounted) return;
    final onOpenCart = widget.onOpenCart;
    if (onOpenCart != null) {
      onOpenCart();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(AppRoutes.cart);
    }
  }

  Future<void> _openFarmerStore(String farmerId) async {
    final onOpenFarmerStore = widget.onOpenFarmerStore;
    if (onOpenFarmerStore != null) {
      onOpenFarmerStore(farmerId);
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await router.push(AppRoutes.farmerStore.replaceFirst(':id', farmerId));
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => FarmerStoreScreen(farmerId: farmerId),
        ),
      );
    }
    if (!mounted || widget.productId.isEmpty) return;
    await context.read<ProductDetailProvider>().load(widget.productId);
  }

  Future<void> _handleAddToCart(
    ProductDetailProvider detail,
    CartProvider cartProvider,
  ) async {
    final message = await detail.addToCart(cartProvider);
    if (!mounted || message != null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Ditambahkan ke keranjang'),
          action: SnackBarAction(label: 'Lihat', onPressed: _openCart),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.productId.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Produk')),
        body: const EmptyView(message: 'Produk tidak tersedia lagi'),
      );
    }

    final detail = context.watch<ProductDetailProvider>();
    final cartProvider = context.watch<CartProvider>();
    final itemCount = cartProvider.itemCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Produk'),
        actions: [
          IconButton(
            tooltip: 'Keranjang',
            onPressed: _openCart,
            icon: Badge.count(
              count: itemCount,
              isLabelVisible: itemCount > 0,
              child: const Icon(Icons.shopping_cart_outlined),
            ),
          ),
        ],
      ),
      body: _buildBody(context, detail, cartProvider),
    );
  }

  Widget _buildBody(
    BuildContext context,
    ProductDetailProvider detail,
    CartProvider cartProvider,
  ) {
    if (detail.isLoading) {
      return const SkeletonDetail();
    }
    if (detail.error != null) {
      return ErrorView(
        error: detail.error!,
        onRetry: () => detail.load(widget.productId),
      );
    }
    final product = detail.product;
    if (detail.isNotFound || product == null) {
      return EmptyView(
        message: 'Produk tidak tersedia lagi',
        actionLabel: 'Kembali',
        onAction: () => Navigator.of(context).maybePop(),
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isLandscape =
        MediaQuery.sizeOf(context).width > MediaQuery.sizeOf(context).height;
    final inCart = cartProvider.quantityOf(product.id);
    final validationMessage =
        detail.quantityError ??
        (!detail.isOutOfStock && inCart >= product.stock
            ? CartProvider.maxStockMessage
            : null);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PhotoGallery(
            photoUrls: detail.photoUrls,
            controller: _pageController,
            currentPage: _currentPage,
            height: isLandscape ? 180 : 240,
            isOutOfStock: detail.isOutOfStock,
            imageProviderBuilder: widget.imageProviderBuilder,
            onPageChanged: (index) => setState(() => _currentPage = index),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _ProductInfoSection(product: product, inCart: inCart),
                const SizedBox(height: AppSpacing.sm),
                _FarmerCard(
                  farmerName: product.farmerName,
                  avatarUrl: detail.farmerAvatarUrl,
                  distanceKm: detail.distanceKm,
                  imageProviderBuilder: widget.imageProviderBuilder,
                  onTap: () => _openFarmerStore(product.farmerId),
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: [
                    Text('Jumlah', style: theme.textTheme.titleSmall),
                    const Spacer(),
                    IconButton.outlined(
                      tooltip: 'Kurangi jumlah',
                      onPressed: detail.isOutOfStock || detail.quantity <= 1
                          ? null
                          : detail.decrementQuantity,
                      icon: const Icon(Icons.remove),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      child: Text(
                        '${detail.quantity}',
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    IconButton.outlined(
                      tooltip: 'Tambah jumlah',
                      onPressed: detail.isOutOfStock
                          ? null
                          : () => detail.incrementQuantity(
                              inCartQuantity: inCart,
                            ),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                if (validationMessage != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    validationMessage,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: detail.isOutOfStock
                        ? null
                        : () => _handleAddToCart(detail, cartProvider),
                    child: const Text('Tambah ke Keranjang'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PhotoGallery extends StatelessWidget {
  const _PhotoGallery({
    required this.photoUrls,
    required this.controller,
    required this.currentPage,
    required this.height,
    required this.isOutOfStock,
    required this.onPageChanged,
    this.imageProviderBuilder,
  });

  final List<String> photoUrls;
  final PageController controller;
  final int currentPage;
  final double height;
  final bool isOutOfStock;
  final ValueChanged<int> onPageChanged;
  final ImageProvider? Function(String url)? imageProviderBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final count = photoUrls.isEmpty ? 1 : photoUrls.length;
    final activeIndex = currentPage.clamp(0, count - 1);

    final placeholder = ColoredBox(
      color: colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.eco_outlined,
          size: 48,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );

    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: controller,
            itemCount: count,
            onPageChanged: onPageChanged,
            itemBuilder: (context, index) {
              if (photoUrls.isEmpty) return placeholder;
              final url = photoUrls[index];
              final customProvider = imageProviderBuilder?.call(url);
              if (customProvider != null) {
                return Image(
                  image: customProvider,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => placeholder,
                );
              }
              return Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder,
              );
            },
          ),
          if (isOutOfStock)
            Positioned(
              top: AppSpacing.sm,
              left: AppSpacing.sm,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: colorScheme.errorContainer,
                  shape: const StadiumBorder(),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 4,
                  ),
                  child: Text(
                    'Habis',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.onErrorContainer,
                    ),
                  ),
                ),
              ),
            ),
          if (photoUrls.length > 1)
            Positioned(
              right: AppSpacing.sm,
              bottom: AppSpacing.sm,
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  shape: const StadiumBorder(),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 4,
                  ),
                  child: Text(
                    '${activeIndex + 1} / ${photoUrls.length}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ProductInfoSection extends StatelessWidget {
  const _ProductInfoSection({required this.product, required this.inCart});

  final CatalogProduct product;
  final int inCart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final categoryName = product.categoryName?.trim();
    final unitNote = product.unitNote?.trim();
    final description = product.description?.trim();
    final isOutOfStock = product.stock <= 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (categoryName != null && categoryName.isNotEmpty) ...[
          Chip(label: Text(categoryName), visualDensity: VisualDensity.compact),
          const SizedBox(height: AppSpacing.xs),
        ],
        Text(product.name, style: theme.textTheme.titleLarge),
        const SizedBox(height: AppSpacing.xs),
        PriceText(product.price, unit: product.unit),
        if (unitNote != null && unitNote.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            'Isi per satuan: $unitNote',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.xs),
        if (isOutOfStock)
          Text(
            'Habis',
            style: theme.textTheme.labelLarge?.copyWith(
              color: colorScheme.error,
            ),
          )
        else
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: 4,
            children: [
              Text(
                'Stok tersedia: ${product.stock}',
                style: theme.textTheme.bodyMedium,
              ),
              if (inCart > 0)
                Text(
                  'Di keranjang: $inCart',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.primary,
                  ),
                ),
            ],
          ),
        if (description != null && description.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.sm),
          Text('Deskripsi', style: theme.textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(description, style: theme.textTheme.bodyMedium),
        ],
      ],
    );
  }
}

class _FarmerCard extends StatelessWidget {
  const _FarmerCard({
    required this.farmerName,
    required this.avatarUrl,
    required this.distanceKm,
    required this.onTap,
    this.imageProviderBuilder,
  });

  final String farmerName;
  final String? avatarUrl;
  final double? distanceKm;
  final VoidCallback onTap;
  final ImageProvider? Function(String url)? imageProviderBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final trimmedName = farmerName.trim();
    final initial = trimmedName.isEmpty ? '?' : trimmedName[0].toUpperCase();
    final url = avatarUrl;
    final customAvatar = url == null ? null : imageProviderBuilder?.call(url);
    final ImageProvider? backgroundImage =
        customAvatar ?? (url == null ? null : NetworkImage(url));

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: colorScheme.primaryContainer,
                foregroundColor: colorScheme.onPrimaryContainer,
                backgroundImage: backgroundImage,
                onBackgroundImageError: backgroundImage == null
                    ? null
                    : (_, _) {},
                child: backgroundImage == null ? Text(initial) : null,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      farmerName,
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (distanceKm != null) ...[
                      const SizedBox(height: 2),
                      DistanceText(distanceKm),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
