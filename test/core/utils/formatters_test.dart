import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nyayur/core/utils/formatters.dart';

void main() {
  setUpAll(() => initializeDateFormatting('id_ID'));

  test('formatRupiah memakai titik ribuan tanpa spasi', () {
    expect(formatRupiah(0), 'Rp0');
    expect(formatRupiah(100), 'Rp100');
    expect(formatRupiah(12000), 'Rp12.000');
    expect(formatRupiah(10000000), 'Rp10.000.000');
  });

  group('formatDistance (LK-05)', () {
    const cases = [
      (0.0, '0 m'),
      (0.8, '800 m'),
      (0.84, '800 m'),
      (0.86, '900 m'),
      (0.94, '900 m'),
      (0.96, '1,0 km'),
      (1.0, '1,0 km'),
      (3.2, '3,2 km'),
      (99.94, '99,9 km'),
      (99.96, '100 km'),
      (100.0, '100 km'),
      (120.0, '120 km'),
      (1250.4, '1.250 km'),
    ];

    for (final (km, label) in cases) {
      test('$km km → $label', () => expect(formatDistance(km), label));
    }
  });

  group('format waktu', () {
    final time = DateTime(2026, 12, 12, 8, 15);

    test('formatDateTime', () {
      expect(formatDateTime(time), '12 Des 2026, 08.15');
      expect(formatDateTime(DateTime(2027, 1, 5, 17)), '5 Jan 2027, 17.00');
    });

    test('formatShortDateTime untuk keranjang (KR-06)', () {
      expect(formatShortDateTime(time), '12 Des, 08.15');
    });

    test('waktu UTC dari Supabase ditampilkan dalam waktu perangkat', () {
      expect(formatDateTime(time.toUtc()), '12 Des 2026, 08.15');
    });
  });
}
