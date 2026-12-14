import 'package:intl/intl.dart';

final _thousands = NumberFormat.decimalPattern('id_ID');

/// "Rp12.000" (ARCHITECTURE 3.6).
String formatRupiah(int amount) => 'Rp${_thousands.format(amount)}';

/// Label jarak LK-05: "800 m", "3,2 km", "120 km".
String formatDistance(double km) {
  final tenths = (km * 10).round();
  if (tenths < 10) return '${tenths * 100} m';
  if (tenths < 1000) return '${tenths ~/ 10},${tenths % 10} km';
  return '${_thousands.format(km.round())} km';
}

// Format waktu butuh initializeDateFormatting('id_ID'), dipanggil di main().

/// "12 Des 2026, 08.15" dalam zona waktu perangkat.
String formatDateTime(DateTime time) =>
    DateFormat('d MMM y, HH.mm', 'id_ID').format(time.toLocal());

/// "12 Des, 08.15", untuk keterangan "Harga per …" di keranjang (KR-06).
String formatShortDateTime(DateTime time) =>
    DateFormat('d MMM, HH.mm', 'id_ID').format(time.toLocal());
