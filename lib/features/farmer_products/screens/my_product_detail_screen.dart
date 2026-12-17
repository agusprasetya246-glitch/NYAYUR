import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/theme/app_spacing.dart';
import 'package:nyayur/core/utils/network_error.dart';
import 'package:nyayur/core/utils/validators.dart';
import 'package:nyayur/core/widgets/confirm_dialog.dart';
import 'package:nyayur/core/widgets/error_view.dart';
import 'package:nyayur/core/widgets/price_text.dart';
import 'package:nyayur/core/widgets/skeleton_detail.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';

import '../models/farmer_product.dart';
import '../providers/my_products_provider.dart';

/// S07 Detail Produk Saya untuk mengelola stok dan status (PR-05–PR-08).
class MyProductDetailScreen extends StatefulWidget {
  const MyProductDetailScreen({super.key, required this.productId});

  final String productId;

  @override
  State<MyProductDetailScreen> createState() => _MyProductDetailScreenState();
}

class _MyProductDetailScreenState extends State<MyProductDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _stockController;
  int _photoIndex = 0;
  bool _returningToProducts = false;

  @override
  void initState() {
    super.initState();
    _stockController = TextEditingController();
    Future.microtask(() => _loadDetail(resetStock: true));
  }

  @override
  void dispose() {
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _loadDetail({bool resetStock = false}) async {
    final provider = context.read<MyProductsProvider>();
    final farmerId = context.read<AuthProvider>().profile?.id;
    if (farmerId == null) {
      _returnToProducts();
      return;
    }

    await provider.loadDetail(farmerId: farmerId, productId: widget.productId);
    if (!mounted) return;

    final product = provider.detailProduct;
    if (product == null && provider.detailError == null) {
      _returnToProducts();
    } else if (resetStock && product != null) {
      _photoIndex = 0;
      _stockController.text = product.stock.toString();
    }
  }

  void _returnToProducts() {
    if (_returningToProducts || !mounted) return;
    _returningToProducts = true;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Produk sudah diarsipkan atau tidak ditemukan.'),
      ),
    );
    context.pop();
  }

  int _currentStock(FarmerProduct product) =>
      int.tryParse(_stockController.text) ?? product.stock;

  void _adjustStock(FarmerProduct product, int amount) {
    final stock = (_currentStock(product) + amount).clamp(0, 9999);
    _stockController.value = TextEditingValue(
      text: stock.toString(),
      selection: TextSelection.collapsed(offset: stock.toString().length),
    );
    setState(() {});
  }

  Future<void> _saveStock() async {
    if (!_formKey.currentState!.validate()) return;
    final stock = int.parse(_stockController.text.trim());
    final provider = context.read<MyProductsProvider>();
    final saved = await provider.updateStock(stock);
    if (!mounted) return;
    if (saved) {
      if (provider.detailProduct == null) {
        _returnToProducts();
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Stok berhasil diperbarui')));
    } else {
      _showActionError(provider.actionError, 'Gagal menyimpan stok');
    }
  }

  Future<void> _setActive(bool isActive) async {
    final provider = context.read<MyProductsProvider>();
    final saved = await provider.updateActive(isActive);
    if (!mounted) return;
    if (!saved) {
      _showActionError(provider.actionError, 'Gagal mengubah status produk');
    } else if (provider.detailProduct == null) {
      _returnToProducts();
    }
  }

  Future<void> _archive() async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Arsipkan produk?',
      message: 'Produk tidak akan tampil lagi, tetapi tetap tercatat di riwayat pesanan',
      confirmLabel: 'Arsipkan',
    );
    if (!confirmed || !mounted) return;

    final provider = context.read<MyProductsProvider>();
    final archived = await provider.archiveDetail();
    if (!mounted) return;
    if (archived) {
      context.pop();
    } else {
      _showActionError(provider.actionError, 'Gagal mengarsipkan produk');
    }
  }

  Future<void> _edit(FarmerProduct product) async {
    await context.push(
      '${AppRoutes.productForm}?id=${Uri.encodeQueryComponent(product.id)}',
    );
    if (!mounted) return;
    await _loadDetail(resetStock: true);
  }

  void _showActionError(Object? error, String fallback) {
    final message = error != null && isNetworkError(error)
        ? 'Tidak ada koneksi internet. Perubahan belum disimpan.'
        : fallback;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Produk Saya')),
      body: Consumer<MyProductsProvider>(
        builder: (context, provider, _) {
          if (provider.loadingDetail) return const SkeletonDetail();
          final error = provider.detailError;
          if (error != null) {
            return ErrorView(
              error: error,
              onRetry: () => _loadDetail(resetStock: true),
            );
          }
          final product = provider.detailProduct;
          if (product == null) return const SizedBox.shrink();
          return _detailContent(product, provider);
        },
      ),
    );
  }

  Widget _detailContent(FarmerProduct product, MyProductsProvider provider) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final photoCount = product.photoUrls.length;
    final actionBusy =
        provider.savingStock || provider.updatingActive || provider.archiving;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (photoCount > 0)
            SizedBox(
              height: 220,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  PageView.builder(
                    key: ValueKey('${product.id}-$photoCount'),
                    itemCount: photoCount,
                    onPageChanged: (index) =>
                        setState(() => _photoIndex = index),
                    itemBuilder: (context, index) => Image.network(
                      product.photoUrls[index],
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => ColoredBox(
                        color: colors.surfaceContainerHighest,
                        child: Icon(
                          Icons.broken_image_outlined,
                          color: colors.onSurfaceVariant,
                          size: 48,
                        ),
                      ),
                    ),
                  ),
                  if (photoCount > 1)
                    Padding(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.scrim,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: AppSpacing.xs,
                          ),
                          child: Text(
                            '${_photoIndex + 1} / $photoCount',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colors.onInverseSurface,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            )
          else
            SizedBox(
              height: 220,
              child: ColoredBox(
                color: colors.surfaceContainerHighest,
                child: Center(
                  child: Icon(
                    Icons.eco_outlined,
                    size: 48,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.md),
          Text(product.name, style: theme.textTheme.headlineSmall),
          const SizedBox(height: AppSpacing.xs),
          Text(product.categoryName ?? 'Kategori tidak tersedia'),
          const SizedBox(height: AppSpacing.sm),
          PriceText(product.price, unit: product.unit),
          if (product.unitNote case final note? when note.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(note),
          ],
          const SizedBox(height: AppSpacing.sm),
          _ProductStatusBadge(product: product),
          const SizedBox(height: AppSpacing.md),
          Text('Stok', style: theme.textTheme.titleMedium),
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Kurangi stok',
                      onPressed: actionBusy
                          ? null
                          : () => _adjustStock(product, -1),
                      icon: const Icon(Icons.remove),
                    ),
                    Expanded(
                      child: TextFormField(
                        controller: _stockController,
                        enabled: !actionBusy,
                        keyboardType: TextInputType.number,
                        textAlign: TextAlign.center,
                        decoration: const InputDecoration(
                          labelText: 'Jumlah stok',
                        ),
                        validator: validateStock,
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Tambah stok',
                      onPressed: actionBusy
                          ? null
                          : () => _adjustStock(product, 1),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: actionBusy ? null : _saveStock,
                    child: provider.savingStock
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Simpan stok'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Aktif'),
            value: product.isActive,
            onChanged: actionBusy ? null : _setActive,
            secondary: provider.updatingActive
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : null,
          ),
          if (product.description case final description?
              when description.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text('Deskripsi', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(description),
          ],
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              OutlinedButton.icon(
                onPressed: actionBusy ? null : () => _edit(product),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit'),
              ),
              OutlinedButton.icon(
                onPressed: actionBusy ? null : _archive,
                icon: provider.archiving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.archive_outlined),
                label: const Text('Arsipkan'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProductStatusBadge extends StatelessWidget {
  const _ProductStatusBadge({required this.product});

  final FarmerProduct product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final (label, background, foreground) = !product.isActive
        ? ('Nonaktif', colors.surfaceContainerHighest, colors.onSurfaceVariant)
        : product.stock == 0
        ? ('Habis', colors.errorContainer, colors.onErrorContainer)
        : ('Aktif', colors.primaryContainer, colors.onPrimaryContainer);

    return DecoratedBox(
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
          style: theme.textTheme.labelMedium?.copyWith(color: foreground),
        ),
      ),
    );
  }
}
