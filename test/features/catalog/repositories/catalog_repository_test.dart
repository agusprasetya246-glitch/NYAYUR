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
    this.onOrder,
  });

  final Future<T>? _future;
  final void Function(String column, Object value)? onEq;
  final void Function(String column, bool? value)? onIsFilter;
  final Future<PostgrestMap?> Function()? onMaybeSingle;
  final Future<T> Function(String column, {required bool ascending})? onOrder;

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
  PostgrestTransformBuilder<T> order(
    String column, {
    bool ascending = false,
    bool nullsFirst = false,
    String? referencedTable,
  }) {
    return _FakePostgrestTransformBuilder<T>(
      onOrder!(column, ascending: ascending),
    );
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
    this.onOrder,
  });

  final void Function(String columns) onSelect;
  final void Function(String column, Object value) onEq;
  final void Function(String column, bool? value) onIsFilter;
  final Future<PostgrestMap?> Function() onMaybeSingle;
  final Future<PostgrestList> Function(
    String column, {
    required bool ascending,
  })?
  onOrder;

  @override
  PostgrestFilterBuilder<PostgrestList> select([String columns = '*']) {
    onSelect(columns);
    return _FakePostgrestFilterBuilder<PostgrestList>(
      onEq: onEq,
      onIsFilter: onIsFilter,
      onMaybeSingle: onMaybeSingle,
      onOrder: onOrder,
    );
  }
}

class _FakeSupabaseClient extends Fake implements SupabaseClient {
  _FakeSupabaseClient({
    this.onRpc,
    this.onTableFrom,
    this.onDetailQuery,
    this.onMaybeSingleByTable,
    this.onOrderedListQuery,
  });

  final Future<dynamic> Function(String fn, Map<String, dynamic>? params)?
  onRpc;
  final void Function(String table)? onTableFrom;
  final Future<PostgrestMap?> Function({
    required String? selectColumns,
    required Map<String, Object> eqFilters,
    required Map<String, bool?> isFilters,
  })?
  onDetailQuery;
  final Future<PostgrestMap?> Function(
    String table, {
    required String? selectColumns,
    required Map<String, Object> eqFilters,
    required Map<String, bool?> isFilters,
  })?
  onMaybeSingleByTable;
  final Future<PostgrestList> Function(
    String table, {
    required String? selectColumns,
    required Map<String, Object> eqFilters,
    required Map<String, bool?> isFilters,
    required String orderColumn,
    required bool ascending,
  })?
  onOrderedListQuery;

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
      onMaybeSingle: () {
        if (onMaybeSingleByTable != null) {
          return onMaybeSingleByTable!(
            table,
            selectColumns: selectColumns,
            eqFilters: eqFilters,
            isFilters: isFilters,
          );
        }
        return onDetailQuery!(
          selectColumns: selectColumns,
          eqFilters: eqFilters,
          isFilters: isFilters,
        );
      },
      onOrder: (column, {required ascending}) => onOrderedListQuery!(
        table,
        selectColumns: selectColumns,
        eqFilters: eqFilters,
        isFilters: isFilters,
        orderColumn: column,
        ascending: ascending,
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

  test('fetchFarmerStore memuat profil, lokasi, dan produk aktif termasuk stok 0', () async {
    const farmerId = '11111111-1111-4111-8111-111111111111';
    final queriedTables = <String>[];
    Map<String, Object>? profileEq;
    Map<String, Object>? productsEq;
    Map<String, bool?>? productsIs;
    String? productsOrderColumn;
    bool? productsAscending;

    final client = _FakeSupabaseClient(
      onTableFrom: queriedTables.add,
      onMaybeSingleByTable:
          (
            table, {
            required selectColumns,
            required eqFilters,
            required isFilters,
          }) async {
            expect(table, 'profiles');
            profileEq = eqFilters;
            return {
              'id': farmerId,
              'full_name': 'Made Sutama',
              'phone': '081234567801',
              'avatar_path': 'farmer-1/avatar.jpg',
              'bio': 'Sayur segar setiap pagi.',
              'pickup_locations': {
                'lat': -8.112,
                'lng': 115.088,
                'landmark': 'Kebun sayur di samping balai banjar',
                'opening_hours': 'Setiap hari 07.00–17.00',
              },
            };
          },
      onOrderedListQuery:
          (
            table, {
            required selectColumns,
            required eqFilters,
            required isFilters,
            required orderColumn,
            required ascending,
          }) async {
            expect(table, 'products');
            productsEq = eqFilters;
            productsIs = isFilters;
            productsOrderColumn = orderColumn;
            productsAscending = ascending;
            return [
              {
                'id': '5eed0000-0000-4000-8000-000000000001',
                'farmer_id': farmerId,
                'name': 'Bayam Hijau',
                'description': 'Dipetik pagi hari.',
                'price': 3000,
                'unit': 'ikat',
                'unit_note': '±250 g',
                'stock': 25,
                'photo_paths': ['seed/bayam.jpg'],
                'created_at': '2026-12-13T01:30:00Z',
              },
              {
                'id': '5eed0000-0000-4000-8000-000000000004',
                'farmer_id': farmerId,
                'name': 'Cabai Rawit',
                'description': 'Pedas, cocok untuk sambal.',
                'price': 8000,
                'unit': 'pack',
                'unit_note': '±100 g',
                'stock': 0,
                'photo_paths': ['seed/cabai-rawit.jpg'],
                'created_at': '2026-12-13T01:00:00Z',
              },
            ];
          },
    );
    final repository = CatalogRepository(client);

    final store = await repository.fetchFarmerStore('  $farmerId  ');

    expect(queriedTables, ['profiles', 'products']);
    expect(profileEq, {'id': farmerId, 'role': 'farmer'});
    // Menyaring hanya produk aktif dan belum diarsipkan, tanpa filter stok > 0.
    expect(productsEq, {'farmer_id': farmerId, 'is_active': true});
    expect(productsIs, {'archived_at': null});
    expect(productsOrderColumn, 'created_at');
    expect(productsAscending, isFalse);

    expect(store, isNotNull);
    expect(store!.id, farmerId);
    expect(store.fullName, 'Made Sutama');
    expect(store.phone, '081234567801');
    expect(store.bio, 'Sayur segar setiap pagi.');
    expect(store.landmark, 'Kebun sayur di samping balai banjar');
    expect(store.openingHours, 'Setiap hari 07.00–17.00');
    expect(store.products, hasLength(2));
    expect(store.products.first.stock, 25);
    expect(store.products.last.name, 'Cabai Rawit');
    expect(store.products.last.stock, 0);
  });

  test('fetchFarmerStore mengembalikan null bila tidak ditemukan atau tanpa pickup location', () async {
    final queriedForEmpty = <String>[];
    final emptyIdRepo = CatalogRepository(
      _FakeSupabaseClient(onTableFrom: queriedForEmpty.add),
    );
    expect(await emptyIdRepo.fetchFarmerStore('   '), isNull);
    expect(queriedForEmpty, isEmpty);

    final notFoundRepo = CatalogRepository(
      _FakeSupabaseClient(
        onMaybeSingleByTable: (
          _, {
          required selectColumns,
          required eqFilters,
          required isFilters,
        }) async => null,
      ),
    );
    expect(await notFoundRepo.fetchFarmerStore('missing-farmer'), isNull);

    final queriedForNoPickup = <String>[];
    final noPickupRepo = CatalogRepository(
      _FakeSupabaseClient(
        onTableFrom: queriedForNoPickup.add,
        onMaybeSingleByTable:
            (
              _, {
              required selectColumns,
              required eqFilters,
              required isFilters,
            }) async => {
              'id': 'farmer-no-pickup',
              'full_name': 'Petani Baru',
              'phone': '081234567899',
              'avatar_path': null,
              'bio': null,
              'pickup_locations': null,
            },
      ),
    );
    expect(await noPickupRepo.fetchFarmerStore('farmer-no-pickup'), isNull);
    // Tidak melanjutkan query ke tabel products bila pickup_locations belum diisi.
    expect(queriedForNoPickup, ['profiles']);
  });

  test(
    'fetchFarmerStore meneruskan SocketException dan PostgrestException',
    () async {
      final offlineRepo = CatalogRepository(
        _FakeSupabaseClient(
          onMaybeSingleByTable: (
            _, {
            required selectColumns,
            required eqFilters,
            required isFilters,
          }) async => throw const SocketException('offline'),
        ),
      );
      await expectLater(
        offlineRepo.fetchFarmerStore('farmer-1'),
        throwsA(isA<SocketException>()),
      );

      final productsErrorRepo = CatalogRepository(
        _FakeSupabaseClient(
          onMaybeSingleByTable:
              (
                _, {
                required selectColumns,
                required eqFilters,
                required isFilters,
              }) async => {
                'id': 'farmer-1',
                'full_name': 'Made Sutama',
                'phone': '081234567801',
                'avatar_path': null,
                'bio': null,
                'pickup_locations': {
                  'lat': -8.112,
                  'lng': 115.088,
                  'landmark': 'Samping balai banjar',
                  'opening_hours': 'Setiap hari 07.00–17.00',
                },
              },
          onOrderedListQuery:
              (
                _, {
                required selectColumns,
                required eqFilters,
                required isFilters,
                required orderColumn,
                required ascending,
              }) async => throw const PostgrestException(
                message: 'Gagal memuat produk',
              ),
        ),
      );
      await expectLater(
        productsErrorRepo.fetchFarmerStore('farmer-1'),
        throwsA(isA<PostgrestException>()),
      );
    },
  );

  test(
    'fetchFarmerMap mengirim koordinat GPS aktif dan mem-parsing hasil RPC',
    () async {
      String? calledFn;
      Map<String, dynamic>? calledParams;

      final client = _FakeSupabaseClient(
        onRpc: (fn, params) async {
          calledFn = fn;
          calledParams = params;
          return [
            {
              'farmer_id': '11111111-1111-4111-8111-111111111111',
              'farmer_name': 'Made Sutama',
              'farmer_avatar_path': 'farmer-1/avatar.jpg',
              'farmer_lat': -8.112,
              'farmer_lng': 115.088,
              'product_count': 3,
              'distance_km': 0.9,
            },
          ];
        },
      );
      final repository = CatalogRepository(client);

      final pins = await repository.fetchFarmerMap(lat: -8.12, lng: 115.088);

      expect(calledFn, 'get_farmer_map');
      expect(calledParams, {'lat': -8.12, 'lng': 115.088});
      expect(pins, hasLength(1));
      expect(pins.single.farmerId, '11111111-1111-4111-8111-111111111111');
      expect(pins.single.farmerName, 'Made Sutama');
      expect(pins.single.farmerAvatarPath, 'farmer-1/avatar.jpg');
      expect(pins.single.farmerLat, -8.112);
      expect(pins.single.farmerLng, 115.088);
      expect(pins.single.productCount, 3);
      expect(pins.single.distanceKm, 0.9);
    },
  );

  test('fetchFarmerMap mengirim lat dan lng null saat tanpa GPS', () async {
    Map<String, dynamic>? calledParams;

    final client = _FakeSupabaseClient(
      onRpc: (_, params) async {
        calledParams = params;
        return [
          {
            'farmer_id': '22222222-2222-4222-8222-222222222222',
            'farmer_name': 'Ketut Ayu',
            'farmer_avatar_path': null,
            'farmer_lat': -8.13,
            'farmer_lng': 115.1,
            'product_count': 2,
            'distance_km': null,
          },
        ];
      },
    );
    final repository = CatalogRepository(client);

    final pins = await repository.fetchFarmerMap();

    expect(calledParams, {'lat': null, 'lng': null});
    expect(pins, hasLength(1));
    expect(pins.single.farmerName, 'Ketut Ayu');
    expect(pins.single.farmerAvatarPath, isNull);
    expect(pins.single.distanceKm, isNull);
  });

  test(
    'fetchFarmerMap meneruskan SocketException dan PostgrestException',
    () async {
      final networkRepo = CatalogRepository(
        _FakeSupabaseClient(
          onRpc: (_, _) async => throw const SocketException('offline'),
        ),
      );
      await expectLater(
        networkRepo.fetchFarmerMap(lat: -8.12, lng: 115.088),
        throwsA(isA<SocketException>()),
      );

      final serverRepo = CatalogRepository(
        _FakeSupabaseClient(
          onRpc: (_, _) async => throw const PostgrestException(
            message: 'RPC get_farmer_map gagal',
          ),
        ),
      );
      await expectLater(
        serverRepo.fetchFarmerMap(),
        throwsA(isA<PostgrestException>()),
      );
    },
  );
}
