import 'package:latlong2/latlong.dart';
import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/core/services/location_status.dart';

/// `LocationService` tiruan untuk unit dan widget test tanpa GPS sungguhan.
class FakeLocationService implements LocationService {
  FakeLocationService({
    this.status = LocationStatus.granted,
    this.position = const LatLng(-8.112, 115.088),
  });

  LocationStatus status;
  LatLng? position;
  var openLocationSettingsCalled = 0;
  var openAppSettingsCalled = 0;

  @override
  Future<LocationStatus> requestAccess() async => status;

  @override
  Future<LatLng?> currentPosition() async => position;

  @override
  Future<bool> openLocationSettings() async {
    openLocationSettingsCalled++;
    return true;
  }

  @override
  Future<bool> openAppSettings() async {
    openAppSettingsCalled++;
    return true;
  }
}
