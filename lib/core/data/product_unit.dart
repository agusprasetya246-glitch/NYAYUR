/// Satuan produk (PR-01). Nilai database `product_unit` sama dengan [name];
/// baca dengan `ProductUnit.values.byName(value)`.
enum ProductUnit {
  kg,
  ikat,
  buah,
  pack;

  /// Satuan ditampilkan apa adanya, misalnya "Rp12.000/kg".
  String get label => name;
}
