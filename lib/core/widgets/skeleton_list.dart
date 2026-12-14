import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import 'skeleton_box.dart';

/// Skeleton daftar kartu saat memuat (S05, S15).
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Memuat',
    child: ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.sm),
      itemCount: 6,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
      itemBuilder: (_, _) => const Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: [
              SkeletonBox(width: 64, height: 64),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(height: 16),
                    SizedBox(height: AppSpacing.xs),
                    SkeletonBox(width: 120, height: 14),
                    SizedBox(height: AppSpacing.xs),
                    SkeletonBox(width: 80, height: 14),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
