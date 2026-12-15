import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:url_launcher/url_launcher.dart';

/// Ubin OpenStreetMap beserta atribusinya, dipasang sebagai anak [FlutterMap].
class OsmTileLayer extends StatelessWidget {
  const OsmTileLayer({super.key, this.errorTileCallback});

  /// Dipanggil saat ubin gagal dimuat, untuk pesan "Peta gagal dimuat".
  /// Coba lagi cukup dengan mengganti `key` layer ini.
  final ErrorTileCallBack? errorTileCallback;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      TileLayer(
        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        // Kebijakan ubin OSM mewajibkan User-Agent yang mengenali aplikasi.
        userAgentPackageName: 'id.ac.undiksha.nyayur',
        errorTileCallback: errorTileCallback,
      ),
      // Hanya sisi kiri dan kanan (lanskap): jarak bar navigasi bawah membuat
      // atribusi melayang di peta kecil pada screen tanpa bottom navigation.
      SafeArea(
        top: false,
        bottom: false,
        child: SimpleAttributionLayer.singleLink(
          text: '© kontributor OpenStreetMap',
          onTap: () => launchUrl(
            Uri.parse('https://www.openstreetmap.org/copyright'),
          ),
          backgroundColor: Theme.of(context).colorScheme.surface,
        ),
      ),
    ],
  );
}
