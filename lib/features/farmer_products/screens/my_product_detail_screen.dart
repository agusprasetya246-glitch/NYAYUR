import 'package:flutter/material.dart';

/// S07 Detail Produk Saya. Placeholder dari T05, isinya dibuat di T14.
class MyProductDetailScreen extends StatelessWidget {
  const MyProductDetailScreen({super.key, required this.productId});

  final String productId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('Detail Produk Saya')));
  }
}
