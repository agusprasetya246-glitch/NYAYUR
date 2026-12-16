import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/core/services/location_status.dart';

import '../models/pickup_location.dart';
import '../repositories/pickup_location_repository.dart';

/// State dan draf S08 Lokasi Pengambilan (LK-01, LK-06, LK-07).
/// Draf disimpan di provider agar tidak hilang saat `ShellRoute` membangun
/// ulang screen ketika petani berpindah tab.
class PickupLocationProvider extends ChangeNotifier {
  PickupLocationProvider(this._repository, this._locationService);

  final PickupLocationRepository _repository;
  final LocationService _locationService;

  static const LatLng indonesiaCenter = LatLng(-2.5, 118.0);
  static const double indonesiaZoom = 4.5;
  static const double localZoom = 15.0;

  String? _farmerId;
  bool _initialized = false;
  bool _loading = false;
  bool _saving = false;
  bool _locating = false;
  Object? _error;

  PickupLocation? _saved;
  LatLng? _pin;
  LatLng _initialCenter = indonesiaCenter;
  double _initialZoom = indonesiaZoom;
  String _landmark = '';
  String _openingHours = '';

  bool get loading => _loading;
  bool get saving => _saving;
  bool get locating => _locating;
  Object? get error => _error;
  PickupLocation? get saved => _saved;
  LatLng? get pin => _pin;
  LatLng get initialCenter => _initialCenter;
  double get initialZoom => _initialZoom;
  String get landmark => _landmark;
  String get openingHours => _openingHours;
  bool get initialized => _initialized;

  bool get hasUnsavedChanges {
    if (!_initialized) return false;
    final saved = _saved;
    if (saved == null) {
      return _pin != null ||
          _landmark.trim().isNotEmpty ||
          _openingHours.trim().isNotEmpty;
    }
    return _pin?.latitude != saved.lat ||
        _pin?.longitude != saved.lng ||
        _landmark.trim() != saved.landmark ||
        _openingHours.trim() != saved.openingHours;
  }

  /// Memuat lokasi tersimpan atau posisi awal GPS. Jika petani yang sama
  /// kembali ke tab S08 sebelum menyimpan, draf yang sudah diisi dipertahankan.
  Future<void> load(String farmerId, {bool force = false}) async {
    if (_farmerId != farmerId) {
      _farmerId = farmerId;
      _initialized = false;
      _saved = null;
      _pin = null;
      _initialCenter = indonesiaCenter;
      _initialZoom = indonesiaZoom;
      _landmark = '';
      _openingHours = '';
      _error = null;
    }
    if (_loading || (_initialized && !force)) return;

    _loading = true;
    _error = null;
    notifyListeners();

    try {
      final location = await _repository.fetch(farmerId);
      if (location != null) {
        _saved = location;
        final pos = LatLng(location.lat, location.lng);
        _pin = pos;
        _initialCenter = pos;
        _initialZoom = localZoom;
        _landmark = location.landmark;
        _openingHours = location.openingHours;
      } else {
        _saved = null;
        final pos = await _currentGpsIfGranted();
        if (pos != null) {
          _pin = pos;
          _initialCenter = pos;
          _initialZoom = localZoom;
        } else {
          _pin = null;
          _initialCenter = indonesiaCenter;
          _initialZoom = indonesiaZoom;
        }
      }
      _initialized = true;
    } catch (error) {
      _error = error;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<LatLng?> _currentGpsIfGranted() async {
    final status = await _locationService.requestAccess();
    if (status != LocationStatus.granted) return null;
    return _locationService.currentPosition();
  }

  /// Memindahkan pin ke posisi GPS saat ini (tombol "Lokasi saya").
  Future<(LocationStatus, LatLng?)> moveToMyLocation() async {
    _locating = true;
    notifyListeners();
    try {
      final status = await _locationService.requestAccess();
      if (status != LocationStatus.granted) return (status, null);
      final pos = await _locationService.currentPosition();
      if (pos != null) {
        _pin = pos;
      }
      return (status, pos);
    } finally {
      _locating = false;
      notifyListeners();
    }
  }

  Future<bool> openLocationSettings() => _locationService.openLocationSettings();

  Future<bool> openAppSettings() => _locationService.openAppSettings();

  void setPin(LatLng position) {
    _pin = position;
    notifyListeners();
  }

  void setLandmark(String value) {
    _landmark = value;
    notifyListeners();
  }

  void setOpeningHours(String value) {
    _openingHours = value;
    notifyListeners();
  }

  /// Membuang perubahan draf agar kembali ke kondisi tersimpan (atau kosong).
  void discardChanges() {
    final saved = _saved;
    if (saved == null) {
      _pin = null;
      _landmark = '';
      _openingHours = '';
    } else {
      _pin = LatLng(saved.lat, saved.lng);
      _landmark = saved.landmark;
      _openingHours = saved.openingHours;
    }
    notifyListeners();
  }

  /// Menyimpan lokasi ke database; mengembalikan `null` jika berhasil atau
  /// objek error jika gagal (draf tetap dipertahankan).
  Future<Object?> save(String farmerId) async {
    final pin = _pin;
    if (pin == null || _saving) return null;

    _saving = true;
    notifyListeners();
    try {
      final saved = await _repository.save(
        PickupLocation(
          farmerId: farmerId,
          lat: pin.latitude,
          lng: pin.longitude,
          landmark: _landmark.trim(),
          openingHours: _openingHours.trim(),
        ),
      );
      _saved = saved;
      _pin = LatLng(saved.lat, saved.lng);
      _landmark = saved.landmark;
      _openingHours = saved.openingHours;
      _initialized = true;
      return null;
    } catch (error) {
      return error;
    } finally {
      _saving = false;
      notifyListeners();
    }
  }
}
