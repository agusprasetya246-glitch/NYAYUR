import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/utils/whatsapp.dart';

void main() {
  test('tautan toko: nomor 08 menjadi 628 dan pesan awal S11', () {
    final uri = whatsAppStoreUri('081234567890');

    expect(uri.scheme, 'https');
    expect(uri.host, 'wa.me');
    expect(uri.path, '/6281234567890');
    expect(
      uri.queryParameters['text'],
      'Halo, saya melihat toko Anda di Nyayur.',
    );
  });

  test('tautan pesanan: pesan awal S16 dengan kode pesanan', () {
    final uri = whatsAppOrderUri('0812345678', 'NYR-7K3Q2M');

    expect(uri.path, '/62812345678');
    expect(
      uri.queryParameters['text'],
      'Halo, saya menghubungi terkait pesanan NYR-7K3Q2M di Nyayur.',
    );
  });

  test('spasi di pesan di-encode sebagai %20, bukan +', () {
    final link = whatsAppStoreUri('081234567890').toString();

    expect(link, contains('Halo%2C%20saya'));
    expect(link, isNot(contains('+')));
  });
}
