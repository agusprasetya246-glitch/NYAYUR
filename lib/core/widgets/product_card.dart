import 'package:flutter/material.dart';

import '../data/product_unit.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import 'distance_text.dart';
import 'price_text.dart';

/// Kartu produk untuk grid katalog (S09) dan profil toko petani (S11).
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.name,
    required this.price,
    required this.unit,
    this.photoUrl,
    this.imageProvider,
    this.farmerName,
    this.distanceKm,
    this.stock = 1,
    this.onTap,
  });

  final String name;
  final int price;
  final ProductUnit unit;
  final String? photoUrl;

  /// Alternatif gambar lokal (misalnya untuk pengujian tanpa internet).
  final ImageProvider? imageProvider;
  final String? farmerName;
  final double? distanceKm;
  final int stock;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final farmerName = this.farmerName?.trim();
    final isOutOfStock = stock <= 0;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final photo = _ProductPhoto(
              photoUrl: photoUrl,
              imageProvider: imageProvider,
              isOutOfStock: isOutOfStock,
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: constraints.hasBoundedHeight
                  ? MainAxisSize.max
                  : MainAxisSize.min,
              children: [
                // Mengisi sisa tinggi sel grid agar tidak overflow di 360x640.
                if (constraints.hasBoundedHeight)
                  Expanded(child: photo)
                else
                  AspectRatio(aspectRatio: 4 / 3, child: photo),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.xs),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        name,
                        style: theme.textTheme.titleSmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      PriceText(price, unit: unit),
                      if (farmerName != null && farmerName.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          farmerName,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (distanceKm != null) const SizedBox(height: 2),
                      DistanceText(distanceKm),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProductPhoto extends StatelessWidget {
  const _ProductPhoto({
    required this.photoUrl,
    required this.imageProvider,
    required this.isOutOfStock,
  });

  final String? photoUrl;
  final ImageProvider? imageProvider;
  final bool isOutOfStock;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final url = photoUrl?.trim();
    final placeholder = ColoredBox(
      color: colorScheme.surfaceContainerHighest,
      child: Center(
        child: Icon(
          Icons.eco_outlined,
          size: 36,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );

    Widget image;
    if (imageProvider != null) {
      image = Image(
        image: imageProvider!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      );
    } else if (url != null && url.isNotEmpty) {
      image = Image.network(
        url,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      );
    } else {
      image = placeholder;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        image,
        if (isOutOfStock)
          Positioned(
            top: AppSpacing.xs,
            left: AppSpacing.xs,
            child: DecoratedBox(
              decoration: const ShapeDecoration(
                color: AppColors.tomatoLight,
                shape: StadiumBorder(),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 2,
                ),
                child: Text(
                  'Habis',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.tomatoDark,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
