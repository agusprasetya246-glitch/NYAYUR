import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/core/services/location_status.dart';
import 'package:nyayur/core/theme/app_theme.dart';
import 'package:nyayur/core/widgets/loading_view.dart';
import 'package:nyayur/core/widgets/osm_tile_layer.dart';
import 'package:nyayur/features/catalog/models/farmer_map_pin.dart';
import 'package:nyayur/features/catalog/providers/farmer_map_provider.dart';
import 'package:nyayur/features/catalog/repositories/catalog_repository.dart';
import 'package:nyayur/features/catalog/screens/farmer_map_screen.dart';
import 'package:provider/provider.dart';

const _buyerPos = LatLng(-8.112, 115.088);

class _FakeCatalogRepository extends Fake implements CatalogRepository {
  _FakeCatalogRepository({this.onFetchMap});

  final Future<List<FarmerMapPin>> Function(double? lat, double? lng)?
  onFetchMap;
  int fetchCount = 0;

  @override
  Future<List<FarmerMapPin>> fetchFarmerMap({double? lat, double? lng}) async {
    fetchCount++;
    if (onFetchMap != null) return onFetchMap!(lat, lng);
    return const [];
  }

  @override
  String? avatarUrl(String? path) => null;
}

class _FakeLocationService implements LocationService {
  _FakeLocationService({this.status = LocationStatus.granted});

  LocationStatus status;
  LatLng? position = _buyerPos;

  @override
  Future<LocationStatus> requestAccess() async => status;

  @override
  Future<LatLng?> currentPosition() async => position;

  @override
  Future<bool> openLocationSettings() async => true;

  @override
  Future<bool> openAppSettings() async => true;
}

class _FakeTileImage extends Fake implements TileImage {}

FarmerMapPin _pin({
  String id = 'farmer-1',
  String name = 'Made Sutama',
  double lat = -8.115,
  double lng = 115.090,
  int productCount = 3,
  double? distanceKm = 0.4,
}) {
  return FarmerMapPin(
    farmerId: id,
    farmerName: name,
    farmerLat: lat,
    farmerLng: lng,
    productCount: productCount,
    distanceKm: distanceKm,
  );
}

List<FarmerMapPin> _twoPins(double? lat) => [
  _pin(distanceKm: lat == null ? null : 0.4),
  _pin(
    id: 'farmer-2',
    name: 'Ketut Ayu',
    lat: -8.108,
    lng: 115.084,
    productCount: 2,
    distanceKm: lat == null ? null : 0.6,
  ),
];

Finder _pinFinder(String name) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == 'Pin $name',
);

FarmerMapProvider _provider({
  required _FakeCatalogRepository repo,
  required _FakeLocationService location,
}) => FarmerMapProvider(catalogRepository: repo, locationService: location);

Widget _app(FarmerMapProvider provider, {void Function(String)? onOpen}) {
  return ChangeNotifierProvider<FarmerMapProvider>.value(
    value: provider,
    child: MaterialApp(
      theme: AppTheme.light,
      home: FarmerMapScreen(onOpenFarmerStore: onOpen),
    ),
  );
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('menampilkan LoadingView saat memuat', (tester) async {
    final completer = Completer<List<FarmerMapPin>>();
    final provider = _provider(
      repo: _FakeCatalogRepository(onFetchMap: (_, _) => completer.future),
      location: _FakeLocationService(),
    );

    await tester.pumpWidget(_app(provider));
    await tester.pump();
    await tester.pump();

    expect(find.byType(LoadingView), findsOneWidget);

    completer.complete(const []);
    await _settle(tester);
    expect(find.byType(LoadingView), findsNothing);
  });

  testWidgets('menampilkan pesan kosong saat tidak ada petani', (tester) async {
    final provider = _provider(
      repo: _FakeCatalogRepository(),
      location: _FakeLocationService(),
    );

    await tester.pumpWidget(_app(provider));
    await _settle(tester);

    expect(
      find.text('Belum ada petani dengan produk tersedia'),
      findsOneWidget,
    );
    expect(find.byType(FlutterMap), findsNothing);
  });

  testWidgets('gagal memuat data menampilkan ErrorView dan Coba lagi', (
    tester,
  ) async {
    var shouldFail = true;
    final repo = _FakeCatalogRepository(
      onFetchMap: (lat, _) async {
        if (shouldFail) throw const SocketException('offline');
        return _twoPins(lat);
      },
    );
    final provider = _provider(repo: repo, location: _FakeLocationService());

    await tester.pumpWidget(_app(provider));
    await _settle(tester);

    expect(find.text('Tidak ada koneksi internet'), findsOneWidget);
    expect(find.byType(FlutterMap), findsNothing);

    shouldFail = false;
    await tester.tap(find.text('Coba lagi'));
    await _settle(tester);

    expect(repo.fetchCount, 2);
    expect(find.byType(FlutterMap), findsOneWidget);
  });

  testWidgets('gagal memuat ubin menampilkan banner dan Coba lagi memuat '
      'ulang OsmTileLayer', (tester) async {
    final provider = _provider(
      repo: _FakeCatalogRepository(onFetchMap: (lat, _) async => _twoPins(lat)),
      location: _FakeLocationService(),
    );

    await tester.pumpWidget(_app(provider));
    await _settle(tester);

    final layer = tester.widget<OsmTileLayer>(find.byType(OsmTileLayer));
    expect(layer.key, const ValueKey<int>(0));
    layer.errorTileCallback!(
      _FakeTileImage(),
      const SocketException('tile'),
      null,
    );
    await tester.pump();

    expect(find.text('Peta gagal dimuat'), findsOneWidget);
    // Data petani tetap tampil: error ubin dipisah dari error data.
    expect(_pinFinder('Made Sutama'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Coba lagi'));
    await tester.pump();

    final reloaded = tester.widget<OsmTileLayer>(find.byType(OsmTileLayer));
    expect(reloaded.key, const ValueKey<int>(1));
  });

  testWidgets('GPS aktif: peta berpusat di pembeli dan penanda pembeli '
      'tampil bersama pin petani', (tester) async {
    final provider = _provider(
      repo: _FakeCatalogRepository(onFetchMap: (lat, _) async => _twoPins(lat)),
      location: _FakeLocationService(),
    );

    await tester.pumpWidget(_app(provider));
    await _settle(tester);

    final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
    expect(map.options.initialCenter, _buyerPos);
    expect(map.options.initialCameraFit, isNull);
    expect(find.byTooltip('Posisi Anda'), findsOneWidget);
    expect(_pinFinder('Made Sutama'), findsOneWidget);
    expect(_pinFinder('Ketut Ayu'), findsOneWidget);
    expect(
      find.text('Aktifkan GPS untuk melihat jarak dan petani terdekat'),
      findsNothing,
    );
  });

  testWidgets('tanpa GPS: banner tampil, semua pin tampil, dan kamera '
      'menyesuaikan seluruh pin', (tester) async {
    final provider = _provider(
      repo: _FakeCatalogRepository(onFetchMap: (lat, _) async => _twoPins(lat)),
      location: _FakeLocationService(status: LocationStatus.denied),
    );

    await tester.pumpWidget(_app(provider));
    await _settle(tester);

    expect(
      find.text('Aktifkan GPS untuk melihat jarak dan petani terdekat'),
      findsOneWidget,
    );
    expect(find.text('Izinkan'), findsOneWidget);
    expect(find.byTooltip('Posisi Anda'), findsNothing);
    expect(_pinFinder('Made Sutama'), findsOneWidget);
    expect(_pinFinder('Ketut Ayu'), findsOneWidget);

    final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
    final fit = map.options.initialCameraFit;
    expect(fit, isA<FitCoordinates>());
    expect((fit! as FitCoordinates).coordinates, [
      const LatLng(-8.115, 115.090),
      const LatLng(-8.108, 115.084),
    ]);
  });

  testWidgets('ketuk pin menampilkan kartu ringkas, ketuk peta menutupnya', (
    tester,
  ) async {
    final provider = _provider(
      repo: _FakeCatalogRepository(onFetchMap: (lat, _) async => _twoPins(lat)),
      location: _FakeLocationService(),
    );

    await tester.pumpWidget(_app(provider));
    await _settle(tester);

    expect(find.text('Lihat Toko'), findsNothing);

    await tester.tap(_pinFinder('Made Sutama'));
    await tester.pump();

    expect(provider.selectedPin?.farmerId, 'farmer-1');
    expect(find.text('Made Sutama'), findsOneWidget);
    expect(find.textContaining('400 m'), findsOneWidget);
    expect(find.text('3 produk tersedia'), findsOneWidget);
    expect(find.text('M'), findsOneWidget); // inisial saat tanpa foto
    expect(find.text('Lihat Toko'), findsOneWidget);

    provider.clearSelectedPin();
    await tester.pump();
    expect(find.text('Lihat Toko'), findsNothing);
  });

  testWidgets('Lihat Toko memanggil callback dengan farmerId pin', (
    tester,
  ) async {
    String? openedId;
    final provider = _provider(
      repo: _FakeCatalogRepository(onFetchMap: (lat, _) async => _twoPins(lat)),
      location: _FakeLocationService(),
    );

    await tester.pumpWidget(_app(provider, onOpen: (id) => openedId = id));
    await _settle(tester);

    await tester.tap(_pinFinder('Ketut Ayu'));
    await tester.pump();
    await tester.tap(find.text('Lihat Toko'));
    await tester.pump();

    expect(openedId, 'farmer-2');
  });

  testWidgets('Lihat Toko lewat GoRouter membuka S11 dengan farmerId benar', (
    tester,
  ) async {
    final provider = _provider(
      repo: _FakeCatalogRepository(onFetchMap: (lat, _) async => _twoPins(lat)),
      location: _FakeLocationService(),
    );
    final router = GoRouter(
      initialLocation: AppRoutes.farmerMap,
      routes: [
        GoRoute(
          path: AppRoutes.farmerMap,
          builder: (_, _) => const FarmerMapScreen(),
        ),
        GoRoute(
          path: AppRoutes.farmerStore,
          builder: (_, state) =>
              Scaffold(body: Text('S11 ${state.pathParameters['id']}')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<FarmerMapProvider>.value(
        value: provider,
        child: MaterialApp.router(theme: AppTheme.light, routerConfig: router),
      ),
    );
    await _settle(tester);

    await tester.tap(_pinFinder('Made Sutama'));
    await tester.pump();
    await tester.tap(find.text('Lihat Toko'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('S11 farmer-1'), findsOneWidget);
  });

  testWidgets('tombol Lokasi saya: izin ditolak menampilkan pesan, izin '
      'diberikan menampilkan penanda pembeli', (tester) async {
    final location = _FakeLocationService(status: LocationStatus.denied);
    final provider = _provider(
      repo: _FakeCatalogRepository(onFetchMap: (lat, _) async => _twoPins(lat)),
      location: location,
    );

    await tester.pumpWidget(_app(provider));
    await _settle(tester);

    await tester.tap(find.text('Lokasi saya'));
    await _settle(tester);
    expect(find.text('Izin lokasi ditolak.'), findsOneWidget);
    expect(find.byTooltip('Posisi Anda'), findsNothing);

    location.status = LocationStatus.granted;
    await tester.tap(find.text('Lokasi saya'));
    await _settle(tester);

    expect(provider.buyerPosition, _buyerPos);
    expect(find.byTooltip('Posisi Anda'), findsOneWidget);
    expect(
      find.text('Aktifkan GPS untuk melihat jarak dan petani terdekat'),
      findsNothing,
    );
  });

  testWidgets('bebas overflow di potret dan lanskap dengan banner dan kartu', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;

    final provider = _provider(
      repo: _FakeCatalogRepository(onFetchMap: (lat, _) async => _twoPins(lat)),
      location: _FakeLocationService(status: LocationStatus.denied),
    );

    for (final size in const [Size(360, 640), Size(640, 360)]) {
      tester.view.physicalSize = size;
      await tester.pumpWidget(_app(provider));
      await _settle(tester);
      provider.selectPin(provider.pins.first);
      await tester.pump();

      expect(find.text('Lihat Toko'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
