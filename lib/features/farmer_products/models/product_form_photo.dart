import 'dart:typed_data';

class ProductFormPhoto {
  const ProductFormPhoto.existing({required this.path, required this.url})
    : bytes = null;

  const ProductFormPhoto.picked(this.bytes) : path = null, url = null;

  final String? path;
  final String? url;
  final Uint8List? bytes;
}
