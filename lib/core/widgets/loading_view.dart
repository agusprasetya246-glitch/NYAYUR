import 'package:flutter/material.dart';

/// Indikator memuat untuk peta (S08, S12) dan proses yang tidak memakai
/// skeleton.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator(semanticsLabel: 'Memuat'));
}
