/// Kategori produk dari tabel `categories` (PR-03), hanya dibaca.
///
/// `package:flutter/foundation.dart` juga punya kelas `Category`; file yang
/// meng-import keduanya memakai `import 'package:flutter/foundation.dart'
/// hide Category;`.
class Category {
  const Category({required this.id, required this.name});

  factory Category.fromJson(Map<String, dynamic> json) =>
      Category(id: json['id'] as int, name: json['name'] as String);

  final int id;
  final String name;
}
