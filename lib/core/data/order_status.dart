/// Status pesanan (PS-04). Nilai database `order_status` sama dengan [name];
/// baca dengan `OrderStatus.values.byName(value)`.
enum OrderStatus {
  pending('Menunggu'),
  accepted('Diterima'),
  ready('Siap diambil'),
  completed('Selesai'),
  rejected('Ditolak'),
  cancelled('Dibatalkan');

  const OrderStatus(this.label);

  final String label;
}
