import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:nyayur/core/widgets/map_preview.dart';
import 'package:nyayur/core/widgets/osm_tile_layer.dart';

import 'test_app.dart';

void _ignoreTileError(TileImage tile, Object error, StackTrace? stackTrace) {}

void main() {
  const samplePosition = LatLng(-8.1167, 115.0883);

  testWidgets('menampilkan pin pada koordinat, atribusi OSM, dan nonaktif gestur', (
    tester,
  ) async {
    await tester.pumpWidget(
      testApp(
        const MapPreview(
          position: samplePosition,
          errorTileCallback: _ignoreTileError,
        ),
      ),
    );

    final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
    expect(map.options.initialCenter, samplePosition);
    expect(map.options.interactionOptions.flags, InteractiveFlag.none);

    expect(find.byType(OsmTileLayer), findsOneWidget);
    expect(find.text('© kontributor OpenStreetMap'), findsOneWidget);

    final markerLayer = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
    expect(markerLayer.markers, hasLength(1));
    expect(markerLayer.markers.single.point, samplePosition);
    expect(find.byIcon(Icons.location_on), findsOneWidget);
  });

  testWidgets('aman di layar potret, lanskap, dan saat keyboard terbuka', (
    tester,
  ) async {
    await pumpInEverySize(
      tester,
      const SingleChildScrollView(
        child: MapPreview(
          position: samplePosition,
          errorTileCallback: _ignoreTileError,
        ),
      ),
    );
  });
}
