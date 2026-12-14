import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:nyayur/core/widgets/osm_tile_layer.dart';

import 'test_app.dart';

void _ignoreTileError(TileImage tile, Object error, StackTrace? stackTrace) {}

void main() {
  testWidgets('ubin OSM dengan User-Agent aplikasi dan atribusi', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        FlutterMap(
          options: const MapOptions(
            initialCenter: LatLng(-8.1167, 115.0883),
            initialZoom: 13,
          ),
          children: const [OsmTileLayer(errorTileCallback: _ignoreTileError)],
        ),
      ),
    );

    final layer = tester.widget<TileLayer>(find.byType(TileLayer));
    expect(layer.urlTemplate, 'https://tile.openstreetmap.org/{z}/{x}/{y}.png');
    expect(
      layer.tileProvider.headers['User-Agent'],
      'flutter_map (id.ac.undiksha.nyayur)',
    );
    expect(layer.errorTileCallback, _ignoreTileError);
    expect(find.text('© kontributor OpenStreetMap'), findsOneWidget);
  });
}
