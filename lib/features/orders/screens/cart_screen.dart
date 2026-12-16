import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/theme/app_spacing.dart';
import 'package:nyayur/core/widgets/distance_text.dart';
import 'package:nyayur/core/widgets/empty_view.dart';
import 'package:nyayur/core/widgets/price_text.dart';

import '../models/cart_item.dart';
import '../providers/cart_provider.dart';

/// S13 Keranjang (ARCHITECTURE 2 S13, KR-01 sampai KR-06).
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      context.read<CartProvider>().refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: const Text('Keranjang')),
      body: cart.isEmpty
          ? EmptyView(
              icon: Icons.shopping_cart_outlined,
              message: 'Keranjang masih kosong',
              actionLabel: 'Mulai belanja',
              onAction: () => context.go(AppRoutes.catalog),
            )
          : Column(
              children: [
                if (cart.refreshing) const LinearProgressIndicator(minHeight: 2),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: cart.refresh,
                    child: _CartList(cart: cart),
                  ),
                ),
                _CheckoutBar(cart: cart, theme: theme),
              ],
            ),
    );
  }
}

class _CartList extends StatelessWidget {
  const _CartList({required this.cart});

  final CartProvider cart;

  @override
  Widget build(BuildContext context) {
    final groups = cart.groupedByFarmer.entries.toList();
    final theme = Theme.of(context);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.sm),
      children: [
        if (cart.hasUnavailableItems)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: cart.removeUnavailableItems,
                icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                label: const Text('Hapus semua yang tidak tersedia'),
              ),
            ),
          ),
        for (var i = 0; i < groups.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          _FarmerGroupSection(
            farmerName: groups[i].value.first.farmerName,
            distanceKm: cart.distanceToFarmer(groups[i].value.first),
            items: groups[i].value,
            cart: cart,
            theme: theme,
          ),
        ],
      ],
    );
  }
}

class _FarmerGroupSection extends StatelessWidget {
  const _FarmerGroupSection({
    required this.farmerName,
    required this.distanceKm,
    required this.items,
    required this.cart,
    required this.theme,
  });

  final String farmerName;
  final double? distanceKm;
  final List<CartItem> items;
  final CartProvider cart;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.xs),
          child: Row(
            children: [
              Icon(
                Icons.storefront_outlined,
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  farmerName,
                  style: theme.textTheme.titleSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (distanceKm != null) ...[
                const SizedBox(width: AppSpacing.xs),
                DistanceText(distanceKm),
              ],
            ],
          ),
        ),
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.xs),
          _CartItemCard(item: items[i], cart: cart, theme: theme),
        ],
      ],
    );
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({
    required this.item,
    required this.cart,
    required this.theme,
  });

  final CartItem item;
  final CartProvider cart;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final colorScheme = theme.colorScheme;
    final canEditQty = item.available && item.stock > 0;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xs + 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ProductThumbnail(photoUrl: item.photoUrl, colorScheme: colorScheme),
            const SizedBox(width: AppSpacing.xs + 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          style: theme.textTheme.titleSmall,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Hapus item',
                        onPressed: () => cart.removeItem(item.productId),
                        icon: const Icon(Icons.delete_outline, size: 20),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 32,
                          minHeight: 32,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  PriceText(item.price, unit: item.unit),
                  if (item.priceUpdated ||
                      item.stockNotice != null ||
                      item.isOutOfStock ||
                      item.isUnavailable) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (item.isUnavailable)
                          _NoticeLabel(
                            text: 'Tidak tersedia',
                            background: colorScheme.errorContainer,
                            foreground: colorScheme.onErrorContainer,
                          ),
                        if (item.isOutOfStock)
                          _NoticeLabel(
                            text: 'Habis',
                            background: colorScheme.errorContainer,
                            foreground: colorScheme.onErrorContainer,
                          ),
                        if (item.priceUpdated)
                          _NoticeLabel(
                            text: 'Harga diperbarui',
                            background: colorScheme.tertiaryContainer,
                            foreground: colorScheme.onTertiaryContainer,
                          ),
                        if (item.stockNotice != null)
                          _NoticeLabel(
                            text: item.stockNotice!,
                            background: colorScheme.secondaryContainer,
                            foreground: colorScheme.onSecondaryContainer,
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: [
                      _QuantityStepper(
                        quantity: item.quantity,
                        enabled: canEditQty,
                        canDecrement: canEditQty && item.quantity > 1,
                        canIncrement: canEditQty && item.quantity < item.stock,
                        onDecrement: () =>
                            cart.updateQuantity(item.productId, item.quantity - 1),
                        onIncrement: () =>
                            cart.updateQuantity(item.productId, item.quantity + 1),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: PriceText(item.subtotal),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductThumbnail extends StatelessWidget {
  const _ProductThumbnail({
    required this.photoUrl,
    required this.colorScheme,
  });

  final String? photoUrl;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    final url = photoUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 64,
        height: 64,
        color: colorScheme.surfaceContainerHighest,
        child: url == null || url.isEmpty
            ? Icon(Icons.eco_outlined, color: colorScheme.onSurfaceVariant)
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Icon(
                  Icons.eco_outlined,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
      ),
    );
  }
}

class _NoticeLabel extends StatelessWidget {
  const _NoticeLabel({
    required this.text,
    required this.background,
    required this.foreground,
  });

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: foreground,
        ),
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.quantity,
    required this.enabled,
    required this.canDecrement,
    required this.canIncrement,
    required this.onDecrement,
    required this.onIncrement,
  });

  final int quantity;
  final bool enabled;
  final bool canDecrement;
  final bool canIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Kurangi jumlah',
            onPressed: canDecrement ? onDecrement : null,
            icon: const Icon(Icons.remove, size: 16),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
            child: Text(
              '$quantity',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: enabled
                    ? colorScheme.onSurface
                    : colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Tambah jumlah',
            onPressed: canIncrement ? onIncrement : null,
            icon: const Icon(Icons.add, size: 16),
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          ),
        ],
      ),
    );
  }
}

class _CheckoutBar extends StatelessWidget {
  const _CheckoutBar({required this.cart, required this.theme});

  final CartProvider cart;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    final colorScheme = theme.colorScheme;
    final syncedLabel = cart.lastSyncedLabel;

    return Material(
      color: colorScheme.surface,
      elevation: 4,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.sm,
            AppSpacing.xs + 4,
            AppSpacing.sm,
            AppSpacing.xs + 4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (cart.refreshFailed) ...[
                if (syncedLabel != null)
                  Text(
                    'Harga per $syncedLabel',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  'Butuh koneksi internet untuk checkout',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.error,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
              ],
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Total',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        PriceText(cart.totalAmount),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  FilledButton(
                    onPressed: cart.canCheckout
                        ? () => context.push(AppRoutes.checkout)
                        : null,
                    child: const Text('Checkout'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
