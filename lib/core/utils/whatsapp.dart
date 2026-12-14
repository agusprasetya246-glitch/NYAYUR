/// Tautan "Hubungi via WhatsApp" di S11, pembeli ke petani (PS-11).
Uri whatsAppStoreUri(String phone) =>
    _whatsAppUri(phone, 'Halo, saya melihat toko Anda di Nyayur.');

/// Tautan "Hubungi via WhatsApp" di S16, dua arah (PS-11).
Uri whatsAppOrderUri(String phone, String orderCode) => _whatsAppUri(
  phone,
  'Halo, saya menghubungi terkait pesanan $orderCode di Nyayur.',
);

// Nomor 08… dijamin CHECK `profiles.phone`, jadi cukup ganti 0 di depan
// dengan 62. encodeComponent memakai %20 untuk spasi, bukan "+".
Uri _whatsAppUri(String phone, String message) => Uri.parse(
  'https://wa.me/62${phone.substring(1)}'
  '?text=${Uri.encodeComponent(message)}',
);
