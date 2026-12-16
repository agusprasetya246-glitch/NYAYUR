import 'package:flutter/material.dart';

/// S16 Detail Pesanan. Placeholder dari T05, diperbarui di T22 untuk menerima
/// [orderId], isi lengkapnya dibuat di T23.
class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, this.orderId});

  final String? orderId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: const Text('Detail Pesanan')));
  }
}
