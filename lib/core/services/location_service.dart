import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'location_status.dart';

/// Izin dan posisi GPS (LK-03, LK-06). Provider menerimanya lewat konstruktor,
/// sehingga test dapat memakai fake yang `implements LocationService`.
class LocationService {
  const LocationService();

  /// Memeriksa GPS dan izin, lalu meminta izin jika belum ditolak permanen.
  Future<LocationStatus> requestAccess() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return LocationStatus.serviceDisabled;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    return switch (permission) {
      LocationPermission.always ||
      LocationPermission.whileInUse => LocationStatus.granted,
      LocationPermission.deniedForever => LocationStatus.deniedForever,
      LocationPermission.denied ||
      LocationPermission.unableToDetermine => LocationStatus.denied,
    };
  }

  /// Posisi saat ini, atau null jika gagal. Posisi tidak disimpan (LK-03).
  Future<LatLng?> currentPosition() async {
    try {
      final position = await Geolocator.getCurrentPosition(
        // GPS tanpa sinyal (misalnya di dalam ruangan) dapat menunggu tanpa
        // batas; batas ini mencegah screen memuat selamanya.
        locationSettings: const LocationSettings(
          timeLimit: Duration(seconds: 15),
        ),
      );
      return LatLng(position.latitude, position.longitude);
    } on Exception {
      return null;
    }
  }

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}
