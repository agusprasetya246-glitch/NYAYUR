import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'osm_tile_layer.dart';

/// Peta kecil pratinjau dengan satu pin di koordinat lokasi pengambilan (S11, S16).
class MapPreview extends StatelessWidget {
  const MapPreview({
    super.key,
    required this.position,
    this.height = 180,
    this.zoom = 15,
    this.errorTileCallback,
  });

  final LatLng position;
  final double height;
  final double zoom;
  final ErrorTileCallBack? errorTileCallback;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: FlutterMap(
        options: MapOptions(
          initialCenter: position,
          initialZoom: zoom,
          interactionOptions: const InteractionOptions(
            flags: InteractiveFlag.none,
          ),
        ),
        children: [
          OsmTileLayer(errorTileCallback: errorTileCallback),
          MarkerLayer(
            markers: [
              Marker(
                point: position,
                width: 36,
                height: 36,
                child: Icon(
                  Icons.location_on,
                  color: Theme.of(context).colorScheme.primary,
                  size: 36,
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
