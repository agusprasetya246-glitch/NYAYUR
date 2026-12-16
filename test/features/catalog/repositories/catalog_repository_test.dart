import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/features/catalog/repositories/catalog_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakePostgrestFilterBuilder<T> extends Fake
    implements PostgrestFilterBuilder<T> {
  _FakePostgrestFilterBuilder(this._future);

  final Future<T> _future;

  @override
  Future<R> then<R>(
    FutureOr<R> Function(T value) onValue, {
    Function? onError,
  }) {
    return _future.then(onValue, onError: onError);
  }
}

class _FakeSupabaseClient extends Fake implements SupabaseClient {
  _FakeSupabaseClient(this._onRpc);

  final Future<dynamic> Function(String fn, Map<String, dynamic>? params)
  _onRpc;

  @override
  PostgrestFilterBuilder<T> rpc<T>(
    String fn, {
    Map<String, dynamic>? params,
    dynamic get = false,
  }) {
    return _FakePostgrestFilterBuilder<T>(
      _onRpc(fn, params).then((value) => value as T),
    );
  }
}

Map<String, dynamic> _sampleProductJson({
  String id = '5eed0000-0000-4000-8000-000000000001',
  String name = 'Bayam Hijau',
  double? distanceKm = 1.2,
}) {
  return {
    'id': id,
    'farmer_id': '11111111-1111-4111-8111-111111111111',
    'farmer_name': 'Made Sutama',
    'farmer_avatar_path': null,
    'farmer_lat': -8.112,
    'farmer_lng': 115.088,
    'name': name,
    'price': 3000,
    'unit': 'ikat',
    'unit_note': '±250 g',
    'stock': 25,
    'photo_paths': ['seed/bayam.jpg'],
    'created_at': '2026-12-13T01:30:00Z',
    'distance_km': distanceKm,
  };
}

void main() {
  test(
    'fetchCatalog mengirim parameter default dan mem-parsing hasil RPC',
    () async {
      String? calledFn;
      Map<String, dynamic>? calledParams;

      final client = _FakeSupabaseClient((fn, params) async {
        calledFn = fn;
        calledParams = params;
        return [_sampleProductJson()];
      });
      final repository = CatalogRepository(client);

      final result = await repository.fetchCatalog();

      expect(calledFn, 'get_catalog');
      expect(calledParams, {
        'lat': null,
        'lng': null,
        'search': null,
        'category_id': null,
        'limit': 20,
        'offset': 0,
      });
      expect(result, hasLength(1));
      expect(result.first.id, '5eed0000-0000-4000-8000-000000000001');
      expect(result.first.name, 'Bayam Hijau');
      expect(result.first.unit, ProductUnit.ikat);
      expect(result.first.distanceKm, 1.2);
    },
  );

  test(
    'fetchCatalog mengirim filter, koordinat, search ter-trim, dan offset',
    () async {
      Map<String, dynamic>? calledParams;

      final client = _FakeSupabaseClient((fn, params) async {
        calledParams = params;
        return [_sampleProductJson(id: 'prod-2', name: 'Tomat Merah')];
      });
      final repository = CatalogRepository(client);

      final result = await repository.fetchCatalog(
        lat: -8.115,
        lng: 115.09,
        search: '  tomat  ',
        categoryId: 2,
        limit: 20,
        offset: 40,
      );

      expect(calledParams, {
        'lat': -8.115,
        'lng': 115.09,
        'search': 'tomat',
        'category_id': 2,
        'limit': 20,
        'offset': 40,
      });
      expect(result.single.name, 'Tomat Merah');
    },
  );

  test('fetchCatalog mengirim search kosong/spasi sebagai null', () async {
    Map<String, dynamic>? calledParams;

    final client = _FakeSupabaseClient((fn, params) async {
      calledParams = params;
      return const <dynamic>[];
    });
    final repository = CatalogRepository(client);

    final result = await repository.fetchCatalog(search: '   ');

    expect(calledParams?['search'], isNull);
    expect(result, isEmpty);
  });

  test(
    'fetchCatalog meneruskan SocketException dan PostgrestException',
    () async {
      final networkRepo = CatalogRepository(
        _FakeSupabaseClient(
          (_, _) async => throw const SocketException('offline'),
        ),
      );
      await expectLater(
        networkRepo.fetchCatalog(),
        throwsA(isA<SocketException>()),
      );

      final serverRepo = CatalogRepository(
        _FakeSupabaseClient(
          (_, _) async => throw const PostgrestException(message: 'RPC gagal'),
        ),
      );
      await expectLater(
        serverRepo.fetchCatalog(),
        throwsA(isA<PostgrestException>()),
      );
    },
  );
}
