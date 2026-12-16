import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/features/catalog/repositories/catalog_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakePostgrestFilterBuilder<T> extends Fake
    implements PostgrestFilterBuilder<T> {
  _FakePostgrestFilterBuilder({
    this._future,
    this.onEq,
    this.onIsFilter,
    this.onMaybeSingle,
  });

  final Future<T>? _future;
  final void Function(String column, Object value)? onEq;
  final void Function(String column, bool? value)? onIsFilter;
  final Future<PostgrestMap?> Function()? onMaybeSingle;

  @override
  PostgrestFilterBuilder<T> eq(String column, Object value) {
    onEq?.call(column, value);
    return this;
  }

  @override
  PostgrestFilterBuilder<T> isFilter(String column, bool? value) {
    onIsFilter?.call(column, value);
    return this;
  }

  @override
  PostgrestTransformBuilder<PostgrestMap?> maybeSingle() {
    return _FakePostgrestTransformBuilder<PostgrestMap?>(onMaybeSingle!());
  }

  @override
  Future<R> then<R>(
    FutureOr<R> Function(T value) onValue, {
    Function? onError,
  }) {
    return _future!.then(onValue, onError: onError);
  }
}

class _FakePostgrestTransformBuilder<T> extends Fake
    implements PostgrestTransformBuilder<T> {
  _FakePostgrestTransformBuilder(this._future);

  final Future<T> _future;

  @override
  Future<R> then<R>(
    FutureOr<R> Function(T value) onValue, {
    Function? onError,
  }) {
    return _future.then(onValue, onError: onError);
  }
}

class _FakeSupabaseQueryBuilder extends Fake implements SupabaseQueryBuilder {
  _FakeSupabaseQueryBuilder({
    required this.onSelect,
    required this.onEq,
    required this.onIsFilter,
    required this.onMaybeSingle,
  });

  final void Function(String columns) onSelect;
  final void Function(String column, Object value) onEq;
  final void Function(String column, bool? value) onIsFilter;
  final Future<PostgrestMap?> Function() onMaybeSingle;

  @override
  PostgrestFilterBuilder<PostgrestList> select([String columns = '*']) {
    onSelect(columns);
    return _FakePostgrestFilterBuilder<PostgrestList>(
      onEq: onEq,
      onIsFilter: onIsFilter,
      onMaybeSingle: onMaybeSingle,
    );
  }
}

class _FakeSupabaseClient extends Fake implements SupabaseClient {
  _FakeSupabaseClient({this.onRpc, this.onTableFrom, this.onDetailQuery});

  final Future<dynamic> Function(String fn, Map<String, dynamic>? params)?
  onRpc;
  final void Function(String table)? onTableFrom;
  final Future<PostgrestMap?> Function({
    required String? selectColumns,
    required Map<String, Object> eqFilters,
    required Map<String, bool?> isFilters,
  })?
  onDetailQuery;

  @override
  final SupabaseStorageClient storage = SupabaseStorageClient(
    'https://contoh.supabase.co/storage/v1',
    const {},
  );

  @override
  PostgrestFilterBuilder<T> rpc<T>(
    String fn, {
    Map<String, dynamic>? params,
    dynamic get = false,
  }) {
    return _FakePostgrestFilterBuilder<T>(
      future: onRpc!(fn, params).then((value) => value as T),
    );
  }

  @override
  SupabaseQueryBuilder from(String table) {
    onTableFrom?.call(table);
    String? selectColumns;
    final eqFilters = <String, Object>{};
    final isFilters = <String, bool?>{};
    return _FakeSupabaseQueryBuilder(
      onSelect: (columns) => selectColumns = columns,
      onEq: (column, value) => eqFilters[column] = value,
      onIsFilter: (column, value) => isFilters[column] = value,
      onMaybeSingle: () => onDetailQuery!(
        selectColumns: selectColumns,
        eqFilters: eqFilters,
        isFilters: isFilters,
      ),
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

Map<String, dynamic> _sampleDetailRow({
  int stock = 0,
  bool includePickup = true,
}) {
  return {
    'id': '5eed0000-0000-4000-8000-000000000004',
    'farmer_id': '11111111-1111-4111-8111-111111111111',
    'name': 'Cabai Rawit',
    'description': 'Pedas segar.',
    'price': 8000,
    'unit': 'pack',
    'unit_note': '±100 g',
    'stock': stock,
    'photo_paths': ['seed/cabai-rawit.jpg'],
    'created_at': '2026-12-13T02:00:00Z',
    'categories': {'name': 'Bumbu & Rempah'},
    'profiles': {
      'full_name': 'Made Sutama',
      'avatar_path': 'farmer-1/avatar.jpg',
      'pickup_locations': includePickup
          ? {'lat': -8.112, 'lng': 115.088}
          : null,
    },
  };
}

void main() {
  test(
    'fetchCatalog mengirim parameter default dan mem-parsing hasil RPC',
    () async {
      String? calledFn;
      Map<String, dynamic>? calledParams;

      final client = _FakeSupabaseClient(
        onRpc: (fn, params) async {
          calledFn = fn;
          calledParams = params;
          return [_sampleProductJson()];
        },
      );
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

      final client = _FakeSupabaseClient(
        onRpc: (fn, params) async {
          calledParams = params;
          return [_sampleProductJson(id: 'prod-2', name: 'Tomat Merah')];
        },
      );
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

    final client = _FakeSupabaseClient(
      onRpc: (fn, params) async {
        calledParams = params;
        return const <dynamic>[];
      },
    );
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
          onRpc: (_, _) async => throw const SocketException('offline'),
        ),
      );
      await expectLater(
        networkRepo.fetchCatalog(),
        throwsA(isA<SocketException>()),
      );

      final serverRepo = CatalogRepository(
        _FakeSupabaseClient(
          onRpc: (_, _) async =>
              throw const PostgrestException(message: 'RPC gagal'),
        ),
      );
      await expectLater(
        serverRepo.fetchCatalog(),
        throwsA(isA<PostgrestException>()),
      );
    },
  );

  test(
    'fetchProductDetail menyaring aktif & belum diarsipkan serta memuat stok 0',
    () async {
      String? queriedTable;
      Map<String, Object>? capturedEqFilters;
      Map<String, bool?>? capturedIsFilters;

      final client = _FakeSupabaseClient(
        onTableFrom: (table) => queriedTable = table,
        onDetailQuery:
            ({
              required selectColumns,
              required eqFilters,
              required isFilters,
            }) async {
              capturedEqFilters = eqFilters;
              capturedIsFilters = isFilters;
              return _sampleDetailRow(stock: 0);
            },
      );
      final repository = CatalogRepository(client);

      final product = await repository.fetchProductDetail(
        '5eed0000-0000-4000-8000-000000000004',
      );

      expect(queriedTable, 'products');
      expect(capturedEqFilters, {
        'id': '5eed0000-0000-4000-8000-000000000004',
        'is_active': true,
      });
      expect(capturedIsFilters, {'archived_at': null});
      expect(product, isNotNull);
      expect(product!.stock, 0);
      expect(product.categoryName, 'Bumbu & Rempah');
      expect(product.description, 'Pedas segar.');
    },
  );

  test('fetchProductDetail mengembalikan null jika tidak tersedia atau tanpa lokasi', () async {
    final notFoundRepo = CatalogRepository(
      _FakeSupabaseClient(
        onDetailQuery: ({
          required selectColumns,
          required eqFilters,
          required isFilters,
        }) async => null,
      ),
    );
    expect(await notFoundRepo.fetchProductDetail('missing'), isNull);

    final noPickupRepo = CatalogRepository(
      _FakeSupabaseClient(
        onDetailQuery: ({
          required selectColumns,
          required eqFilters,
          required isFilters,
        }) async => _sampleDetailRow(includePickup: false),
      ),
    );
    expect(await noPickupRepo.fetchProductDetail('prod-1'), isNull);
  });

  test(
    'fetchProductDetail meneruskan SocketException dan PostgrestException',
    () async {
      final offlineRepo = CatalogRepository(
        _FakeSupabaseClient(
          onDetailQuery: ({
            required selectColumns,
            required eqFilters,
            required isFilters,
          }) async => throw const SocketException('offline'),
        ),
      );
      await expectLater(
        offlineRepo.fetchProductDetail('prod-1'),
        throwsA(isA<SocketException>()),
      );

      final errorRepo = CatalogRepository(
        _FakeSupabaseClient(
          onDetailQuery: ({
            required selectColumns,
            required eqFilters,
            required isFilters,
          }) async => throw const PostgrestException(message: 'Query gagal'),
        ),
      );
      await expectLater(
        errorRepo.fetchProductDetail('prod-1'),
        throwsA(isA<PostgrestException>()),
      );
    },
  );

  test('productPhotoUrl dan avatarUrl menyusun URL publik Storage', () {
    final repository = CatalogRepository(_FakeSupabaseClient());

    expect(
      repository.productPhotoUrl('seed/bayam.jpg'),
      'https://contoh.supabase.co/storage/v1/object/public/product-photos/seed/bayam.jpg',
    );
    expect(
      repository.productPhotoUrl('https://cdn.contoh.id/foto.jpg'),
      'https://cdn.contoh.id/foto.jpg',
    );
    expect(repository.productPhotoUrl('   '), isNull);

    expect(
      repository.avatarUrl('farmer-1/avatar.jpg'),
      'https://contoh.supabase.co/storage/v1/object/public/avatars/farmer-1/avatar.jpg',
    );
    expect(repository.avatarUrl(null), isNull);
    expect(repository.avatarUrl(''), isNull);
  });
}
