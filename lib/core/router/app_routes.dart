/// Path semua screen (ARCHITECTURE 2 dan 5.2).
///
/// Path berparameter memakai pola go_router `:id`; buka dengan
/// `AppRoutes.orderDetail.replaceFirst(':id', id)`. S06 mode edit memakai
/// query `?id=`, karena id hanya ada di mode edit.
class AppRoutes {
  const AppRoutes._();

  static const String splash = '/splash';
  static const String about = '/about';

  // Modul 1 Akun & Profil
  static const String login = '/login'; // S01
  static const String register = '/register'; // S02
  static const String account = '/account'; // S03, tab
  static const String editProfile = '/account/edit'; // S04

  // Modul 2 Produk Petani
  static const String myProducts = '/my-products'; // S05, tab
  static const String productForm = '/product-form'; // S06
  static const String myProductDetail = '/my-products/:id'; // S07
  static const String pickupLocation = '/pickup-location'; // S08, tab

  // Modul 3 Katalog Pembeli
  static const String catalog = '/catalog'; // S09, tab
  static const String productDetail = '/products/:id'; // S10
  static const String farmerStore = '/farmers/:id'; // S11
  static const String farmerMap = '/map'; // S12, tab

  // Modul 4 Pesanan
  static const String cart = '/cart'; // S13, tab
  static const String checkout = '/checkout'; // S14
  static const String orders = '/orders'; // S15, tab
  static const String orderDetail = '/orders/:id'; // S16
}
