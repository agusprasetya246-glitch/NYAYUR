import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import 'skeleton_box.dart';

/// Skeleton grid kartu produk saat memuat (S09, S11).
class SkeletonGrid extends StatelessWidget {
  const SkeletonGrid({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat',
    child: LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GridView.builder(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(AppSpacing.sm),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            // 2 kolom di potret, 3–4 di lanskap (ARCHITECTURE 3.6).
            crossAxisCount: width < 600 ? 2 : (width < 840 ? 3 : 4),
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 0.7,
          ),
          itemCount: 8,
          itemBuilder: (_, _) => const Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Foto mengisi sisa tinggi sel, jadi kartu tidak overflow.
                  Expanded(child: SkeletonBox()),
                  SizedBox(height: AppSpacing.xs),
                  SkeletonBox(height: 16),
                  SizedBox(height: AppSpacing.xs),
                  SkeletonBox(width: 80, height: 14),
                ],
              ),
            ),
          ),
        );
      },
    ),
  );
}
