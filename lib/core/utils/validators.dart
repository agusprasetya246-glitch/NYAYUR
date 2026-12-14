// Validator form (ARCHITECTURE bagian 2 dan 7.2), dipakai langsung sebagai
// `validator:` di `TextFormField`. Panjang teks dihitung dari
// `value.trim().runes.length` agar sama dengan `char_length` di CHECK
// database; password dihitung apa adanya karena dikirim tanpa di-trim.

final _phonePattern = RegExp(r'^08[0-9]{8,11}$');
final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String? validateName(String? value) => _length(value, 'Nama', 3, 50);

String? validatePhone(String? value) {
  final phone = (value ?? '').trim();
  if (phone.isEmpty) return 'Nomor HP wajib diisi';
  return _phonePattern.hasMatch(phone)
      ? null
      : 'Nomor HP diawali 08, 10–13 digit angka';
}

String? validateEmail(String? value) {
  final email = (value ?? '').trim();
  if (email.isEmpty) return 'Email wajib diisi';
  return _emailPattern.hasMatch(email) ? null : 'Format email tidak valid';
}

/// Password baru di S02. S01 (masuk) hanya memeriksa password terisi, karena
/// akun yang dibuat lewat dashboard boleh berpassword kurang dari 8 karakter.
String? validateNewPassword(String? value) {
  final length = (value ?? '').runes.length;
  if (length == 0) return 'Password wajib diisi';
  return length < 8 ? 'Password minimal 8 karakter' : null;
}

String? validatePrice(String? value) =>
    _integer(value, 'Harga', 100, 10000000, 'Rp100–Rp10.000.000');

String? validateStock(String? value) =>
    _integer(value, 'Stok', 0, 9999, '0–9.999');

String? validateLandmark(String? value) => _length(value, 'Patokan', 5, 200);

String? validateOpeningHours(String? value) =>
    _length(value, 'Jam operasional', 3, 100);

/// Catatan pesanan, opsional (PS-08).
String? validateNote(String? value) => _length(value, 'Catatan', 0, 200);

/// Alasan yang diketik saat memilih "Lainnya" (PS-05).
String? validateOtherReason(String? value) => _length(value, 'Alasan', 5, 200);

/// Deskripsi toko petani, opsional (S04).
String? validateBio(String? value) => _length(value, 'Deskripsi toko', 0, 300);

/// Isi per satuan, opsional (S06).
String? validateUnitNote(String? value) =>
    _length(value, 'Isi per satuan', 0, 30);

/// Deskripsi produk, opsional (S06).
String? validateProductDescription(String? value) =>
    _length(value, 'Deskripsi', 0, 500);

String? _length(String? value, String label, int min, int max) {
  final length = (value ?? '').trim().runes.length;
  if (length >= min && length <= max) return null;
  if (length == 0) return '$label wajib diisi';
  return min == 0
      ? '$label maksimal $max karakter'
      : '$label $min–$max karakter';
}

String? _integer(String? value, String label, int min, int max, String range) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return '$label wajib diisi';
  // radix 10 menolak awalan heksadesimal seperti "0x64".
  final number = int.tryParse(text, radix: 10);
  if (number == null) return '$label harus berupa angka bulat';
  return number >= min && number <= max ? null : '$label $range';
}
