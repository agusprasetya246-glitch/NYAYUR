import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import 'skeleton_box.dart';

/// Skeleton halaman detail saat memuat (S03, S07, S10, S16).
class SkeletonDetail extends StatelessWidget {
  const SkeletonDetail({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat',
    // Scroll memotong isi di layar pendek tanpa overflow.
    child: const SingleChildScrollView(
      physics: NeverScrollableScrollPhysics(),
      padding: EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(height: 200),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(width: 200, height: 24),
          SizedBox(height: AppSpacing.xs),
          SkeletonBox(width: 120, height: 16),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: 14),
          SizedBox(height: AppSpacing.xs),
          SkeletonBox(height: 14),
          SizedBox(height: AppSpacing.xs),
          SkeletonBox(width: 160, height: 14),
        ],
      ),
    ),
  );
}
