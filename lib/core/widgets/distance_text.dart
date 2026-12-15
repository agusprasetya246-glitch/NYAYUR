import 'package:flutter/material.dart';

import '../utils/formatters.dart';

/// Label jarak LK-05, misalnya "3,2 km". Tidak tampil jika jarak tidak ada
/// karena GPS pembeli tidak tersedia (LK-06).
class DistanceText extends StatelessWidget {
  const DistanceText(this.km, {super.key});

  final double? km;

  @override
  Widget build(BuildContext context) {
    final km = this.km;
    if (km == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Text.rich(
      TextSpan(
        children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Icon(Icons.place_outlined, size: 14, color: color),
          ),
          TextSpan(text: ' ${formatDistance(km)}'),
        ],
      ),
      style: theme.textTheme.bodySmall?.copyWith(color: color),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
