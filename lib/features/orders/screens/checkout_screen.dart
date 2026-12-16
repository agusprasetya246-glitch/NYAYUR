import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/theme/app_spacing.dart';
import 'package:nyayur/core/utils/formatters.dart';
import 'package:nyayur/core/widgets/distance_text.dart';
import 'package:nyayur/core/widgets/empty_view.dart';
import 'package:nyayur/core/widgets/error_view.dart';
import 'package:nyayur/core/widgets/loading_view.dart';
import 'package:nyayur/core/widgets/price_text.dart';

import '../models/cart_item.dart';
import '../providers/checkout_provider.dart';

/// S14 Checkout (ARCHITECTURE 2 S14, PS-01, PS-02, PS-03, PS-08, PS-09).
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final Map<String, TextEditingController> _noteControllers = {};
  bool _dialogShowing = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      context.read<CheckoutProvider>().prepare();
    });
  }

  @override
  void dispose() {
    for (final controller in _noteControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _controllerFor(String farmerId, String initial) {
    return _noteControllers.putIfAbsent(
      farmerId,
      () => TextEditingController(text: initial),
    );
  }

  void _maybeShowChangesDialog(CheckoutProvider checkout) {
    if (!checkout.hasPendingChanges || _dialogShowing) return;
    _dialogShowing = true;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final proceed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          scrollable: true,
          title: const Text('Perubahan Harga atau Stok'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final message in checkout.changeMessages) ...[
                Text(message),
                const SizedBox(height: AppSpacing.xs),
              ],
              Text(
                'Total baru ${formatRupiah(checkout.totalAmount)}.',
                style: Theme.of(dialogContext).textTheme.titleSmall,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Kembali ke Keranjang'),
            ),
            FilledButton(
              onPressed: checkout.checkoutItems.isEmpty
                  ? null
                  : () => Navigator.pop(dialogContext, true),
              child: const Text('Lanjutkan'),
            ),
          ],
        ),
      );
      _dialogShowing = false;
      if (!mounted) return;

      if (proceed == true) {
        await checkout.continueAfterChanges();
      } else {
        checkout.dismissChanges();
        if (mounted && context.canPop()) {
          context.pop();
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final checkout = context.watch<CheckoutProvider>();
    _maybeShowChangesDialog(checkout);

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: _buildBody(context, checkout),
    );
  }

  Widget _buildBody(BuildContext context, CheckoutProvider checkout) {
    if (checkout.hasSuccess) {
      return _SuccessView(checkout: checkout);
    }

    if (checkout.loading) {
      return const LoadingView();
    }

    if (checkout.checkoutItems.isEmpty) {
      if (checkout.error != null) {
        return ErrorView(error: checkout.error!, onRetry: checkout.prepare);
      }
      return EmptyView(
        icon: Icons.shopping_cart_outlined,
        message: 'Tidak ada produk yang dapat di-checkout',
        actionLabel: 'Kembali ke Keranjang',
        onAction: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go(AppRoutes.cart);
          }
        },
      );
    }

    final theme = Theme.of(context);
    final groups = checkout.groupedByFarmer.entries.toList();

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(AppSpacing.sm),
      children: [
        if (checkout.removedUnavailableNames.isNotEmpty)
          _InfoBanner(
            icon: Icons.info_outline,
            text:
                'Produk tidak tersedia dikeluarkan dari keranjang: '
                '${checkout.removedUnavailableNames.join(', ')}.',
            background: theme.colorScheme.secondaryContainer,
            foreground: theme.colorScheme.onSecondaryContainer,
          ),
        if (checkout.errorMessage != null)
          _InfoBanner(
            icon: Icons.error_outline,
            text: checkout.errorMessage!,
            background: theme.colorScheme.errorContainer,
            foreground: theme.colorScheme.onErrorContainer,
          ),
        for (var i = 0; i < groups.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          _FarmerCheckoutCard(
            farmerId: groups[i].key,
            items: groups[i].value,
            checkout: checkout,
            noteController: _controllerFor(
              groups[i].key,
              checkout.noteFor(groups[i].key),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        _SummaryCard(checkout: checkout),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}

class _InfoBanner extends StatelessWidget {
  const _InfoBanner({
    required this.icon,
    required this.text,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xs + 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: foreground),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  text,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: foreground),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FarmerCheckoutCard extends StatelessWidget {
  const _FarmerCheckoutCard({
    required this.farmerId,
    required this.items,
    required this.checkout,
    required this.noteController,
  });

  final String farmerId;
  final List<CartItem> items;
  final CheckoutProvider checkout;
  final TextEditingController noteController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final pickup = checkout.pickupFor(farmerId);
    final distanceKm = checkout.distanceFor(items.first);
    final farmerSubtotal = items.fold(0, (sum, item) => sum + item.subtotal);

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.storefront_outlined,
                  size: 18,
                  color: colorScheme.primary,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    items.first.farmerName,
                    style: theme.textTheme.titleMedium,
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
            if (pickup != null) ...[
              const SizedBox(height: AppSpacing.xs),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${pickup.landmark}\nJam operasional: ${pickup.openingHours}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const Divider(height: AppSpacing.md),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: theme.textTheme.bodyMedium,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '${item.quantity} × ${formatRupiah(item.price)}/${item.unit.label}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    PriceText(item.subtotal),
                  ],
                ),
              ),
            const Divider(height: AppSpacing.sm),
            Row(
              children: [
                Text('Subtotal', style: theme.textTheme.titleSmall),
                const Spacer(),
                PriceText(farmerSubtotal),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: noteController,
              maxLines: 2,
              minLines: 1,
              decoration: InputDecoration(
                labelText: 'Catatan untuk petani (opsional)',
                hintText: 'Misalnya: Saya ambil sore',
                errorText: checkout.noteErrorFor(farmerId),
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) => checkout.setNote(farmerId, value),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.checkout});

  final CheckoutProvider checkout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final farmerCount = checkout.farmerCount;

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Akan dibuat $farmerCount pesanan terpisah, satu untuk setiap petani',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Pembayaran tunai saat mengambil',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Text('Total', style: theme.textTheme.titleMedium),
                const Spacer(),
                PriceText(checkout.totalAmount),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            FilledButton(
              onPressed: checkout.submitting ? null : checkout.submit,
              child: checkout.submitting
                  ? SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colorScheme.onPrimary,
                      ),
                    )
                  : const Text('Buat Pesanan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SuccessView extends StatelessWidget {
  const _SuccessView({required this.checkout});

  final CheckoutProvider checkout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Icon(Icons.check_circle_outline, size: 56, color: colorScheme.primary),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Pesanan Berhasil Dibuat',
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Pembayaran tunai saat mengambil. Sebutkan kode pesanan saat datang.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final order in checkout.placedOrders) ...[
          Card(
            margin: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          order.code,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: colorScheme.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          checkout.farmerNameFor(order.farmerId),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  PriceText(order.total),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        FilledButton(
          onPressed: () => context.go(AppRoutes.orders),
          child: const Text('Lihat Pesanan'),
        ),
      ],
    );
  }
}
