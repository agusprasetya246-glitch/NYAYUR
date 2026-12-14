import 'package:flutter/material.dart';

import '../data/product_unit.dart';
import '../utils/formatters.dart';

/// Harga "Rp12.000", atau harga per satuan "Rp12.000/kg" dengan satuan yang
/// lebih tenang.
class PriceText extends StatelessWidget {
  const PriceText(this.amount, {super.key, this.unit});

  final int amount;
  final ProductUnit? unit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final unit = this.unit;
    // Harga mengecil, bukan dipotong, agar semua angkanya tetap terlihat.
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text.rich(
        TextSpan(
          text: formatRupiah(amount),
          style: theme.textTheme.titleMedium?.copyWith(
            color: theme.colorScheme.primary,
          ),
          children: [
            if (unit != null)
              TextSpan(
                text: '/${unit.label}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
