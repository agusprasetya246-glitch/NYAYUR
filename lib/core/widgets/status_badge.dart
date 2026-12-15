import 'package:flutter/material.dart';

import '../data/order_status.dart';
import '../theme/app_colors.dart';

/// Badge status pesanan: latar pucat dan teks gelap (ARCHITECTURE 3.2).
class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, {super.key});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch (status) {
      OrderStatus.pending => (AppColors.cornLight, AppColors.cornDark),
      OrderStatus.accepted => (AppColors.eggplantLight, AppColors.eggplantDark),
      OrderStatus.ready => (AppColors.carrotLight, AppColors.carrotDark),
      OrderStatus.completed => (AppColors.greenLight, AppColors.greenDark),
      OrderStatus.rejected ||
      OrderStatus.cancelled => (AppColors.tomatoLight, AppColors.tomatoDark),
    };
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: background,
        shape: const StadiumBorder(),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Text(
          status.label,
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(color: foreground),
        ),
      ),
    );
  }
}
