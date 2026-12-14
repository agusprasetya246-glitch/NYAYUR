import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/utils/validators.dart';

typedef Validator = String? Function(String?);

void main() {
  // (validator, min, max, pesan di luar batas, pesan saat kosong)
  final lengthRules = <String, (Validator, int, int, String, String?)>{
    'validateName': (
      validateName,
      3,
      50,
      'Nama 3–50 karakter',
      'Nama wajib diisi',
    ),
    'validateLandmark': (
      validateLandmark,
      5,
      200,
      'Patokan 5–200 karakter',
      'Patokan wajib diisi',
    ),
    'validateOpeningHours': (
      validateOpeningHours,
      3,
      100,
      'Jam operasional 3–100 karakter',
      'Jam operasional wajib diisi',
    ),
    'validateOtherReason': (
      validateOtherReason,
      5,
      200,
      'Alasan 5–200 karakter',
      'Alasan wajib diisi',
    ),
    'validateNote': (
      validateNote,
      0,
      200,
      'Catatan maksimal 200 karakter',
      null,
    ),
    'validateBio': (
      validateBio,
      0,
      300,
      'Deskripsi toko maksimal 300 karakter',
      null,
    ),
    'validateUnitNote': (
      validateUnitNote,
      0,
      30,
      'Isi per satuan maksimal 30 karakter',
      null,
    ),
    'validateProductDescription': (
      validateProductDescription,
      0,
      500,
      'Deskripsi maksimal 500 karakter',
      null,
    ),
  };

  for (final MapEntry(key: name, value: rule) in lengthRules.entries) {
    final (validate, min, max, rangeError, emptyResult) = rule;

    group('$name ($min–$max karakter)', () {
      test('kosong atau hanya spasi', () {
        expect(validate(null), emptyResult);
        expect(validate('   '), emptyResult);
      });

      test('batas bawah dan batas atas lolos', () {
        if (min > 0) expect(validate('a' * min), isNull);
        expect(validate('a' * max), isNull);
      });

      test('tepat di luar batas ditolak', () {
        if (min > 1) expect(validate('a' * (min - 1)), rangeError);
        expect(validate('a' * (max + 1)), rangeError);
      });

      test('spasi di awal dan akhir tidak dihitung', () {
        expect(validate('  ${'a' * max}  '), isNull);
      });

      test('emoji dihitung satu karakter, sama dengan char_length', () {
        expect(validate('🥬' * max), isNull);
        expect(validate('🥬' * (max + 1)), rangeError);
      });
    });
  }

  group('validatePhone (08, 10–13 digit)', () {
    const error = 'Nomor HP diawali 08, 10–13 digit angka';

    test('kosong wajib diisi', () {
      expect(validatePhone(null), 'Nomor HP wajib diisi');
      expect(validatePhone(' '), 'Nomor HP wajib diisi');
    });

    test('batas bawah dan batas atas lolos', () {
      expect(validatePhone('0812345678'), isNull);
      expect(validatePhone('0812345678901'), isNull);
      expect(validatePhone(' 0812345678 '), isNull);
    });

    test('tepat di luar batas ditolak', () {
      expect(validatePhone('081234567'), error);
      expect(validatePhone('08123456789012'), error);
    });

    test('awalan selain 08 dan karakter bukan angka ditolak', () {
      expect(validatePhone('0912345678'), error);
      expect(validatePhone('62812345678'), error);
      expect(validatePhone('0812-345-678'), error);
    });
  });

  group('validateEmail', () {
    test('kosong wajib diisi', () {
      expect(validateEmail(''), 'Email wajib diisi');
    });

    test('format valid lolos', () {
      expect(validateEmail('budi@contoh.id'), isNull);
      expect(validateEmail(' budi@contoh.id '), isNull);
    });

    test('format tidak valid ditolak', () {
      for (final email in [
        'budi@contoh',
        'budi.contoh.id',
        'bu di@contoh.id',
      ]) {
        expect(validateEmail(email), 'Format email tidak valid', reason: email);
      }
    });
  });

  group('validateNewPassword (minimal 8 karakter, tanpa trim)', () {
    test('kosong wajib diisi', () {
      expect(validateNewPassword(null), 'Password wajib diisi');
    });

    test('batas bawah lolos, tepat di bawahnya ditolak', () {
      expect(validateNewPassword('a' * 8), isNull);
      expect(validateNewPassword('a' * 7), 'Password minimal 8 karakter');
    });

    test('spasi ikut dihitung karena password dikirim apa adanya', () {
      expect(validateNewPassword('  abcdef'), isNull);
    });

    test('emoji dihitung satu karakter', () {
      expect(validateNewPassword('🥬' * 7), 'Password minimal 8 karakter');
    });
  });

  group('validatePrice (Rp100–Rp10.000.000)', () {
    const error = 'Harga Rp100–Rp10.000.000';

    test('kosong wajib diisi', () {
      expect(validatePrice(''), 'Harga wajib diisi');
    });

    test('batas bawah dan batas atas lolos', () {
      expect(validatePrice('100'), isNull);
      expect(validatePrice('10000000'), isNull);
      expect(validatePrice(' 500 '), isNull);
    });

    test('tepat di luar batas ditolak', () {
      expect(validatePrice('99'), error);
      expect(validatePrice('10000001'), error);
    });

    test('bukan bilangan bulat ditolak', () {
      for (final price in ['12.000', '1500,5', '0x64', 'abc']) {
        expect(
          validatePrice(price),
          'Harga harus berupa angka bulat',
          reason: price,
        );
      }
    });
  });

  group('validateStock (0–9.999)', () {
    const error = 'Stok 0–9.999';

    test('kosong wajib diisi', () {
      expect(validateStock(null), 'Stok wajib diisi');
    });

    test('batas bawah dan batas atas lolos', () {
      expect(validateStock('0'), isNull);
      expect(validateStock('9999'), isNull);
    });

    test('tepat di luar batas ditolak', () {
      expect(validateStock('-1'), error);
      expect(validateStock('10000'), error);
    });

    test('bukan bilangan bulat ditolak', () {
      expect(validateStock('1,5'), 'Stok harus berupa angka bulat');
    });
  });
}
