import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import 'package:nyayur/core/services/location_service.dart';
import 'package:nyayur/core/services/location_status.dart';
import 'package:nyayur/features/catalog/models/farmer_map_pin.dart';
import 'package:nyayur/features/catalog/repositories/catalog_repository.dart';

/// Provider state untuk Peta Petani Terdekat (S12).
class FarmerMapProvider extends ChangeNotifier {
  FarmerMapProvider({
    required this._catalogRepository,
    required this._locationService,
  });

  static const LatLng indonesiaCenter = LatLng(-2.5, 118.0);
  static const double indonesiaZoom = 4.5;
  static const double localZoom = 14.0;

  final CatalogRepository _catalogRepository;
  final LocationService _locationService;

  List<FarmerMapPin> _pins = const [];
  Map<String, String?> _avatarUrls = const {};
  LatLng? _buyerPosition;
  FarmerMapPin? _selectedPin;
  LocationStatus? _locationStatus;
  bool _isLoading = false;
  bool _isLocating = false;
  Object? _error;

  int _requestVersion = 0;
  bool _isDisposed = false;

  List<FarmerMapPin> get pins => _pins;
  LatLng? get buyerPosition => _buyerPosition;
  FarmerMapPin? get selectedPin => _selectedPin;
  LocationStatus? get locationStatus => _locationStatus;
  bool get isLoading => _isLoading;
  bool get isLocating => _isLocating;
  Object? get error => _error;

  /// `true` jika izin lokasi ditolak atau layanan GPS mati (LK-06).
  bool get showLocationBanner =>
      _locationStatus != null && _locationStatus != LocationStatus.granted;

  /// URL publik foto profil petani untuk [farmerId].
  String? avatarUrl(String farmerId) => _avatarUrls[farmerId];

  /// URL publik foto profil petani yang pin-nya sedang dipilih.
  String? get selectedPinAvatarUrl =>
      _selectedPin == null ? null : _avatarUrls[_selectedPin!.farmerId];

  /// Memeriksa akses GPS lalu memuat seluruh pin petani tersedia.
  Future<void> load() => _loadMap(updateLocation: true);

  /// Memuat ulang status GPS dan daftar pin petani dari server.
  Future<void> refresh() => _loadMap(updateLocation: true);

  /// Memilih [pin] petani untuk menampilkan kartu ringkas pada peta.
  void selectPin(FarmerMapPin pin) {
    if (_selectedPin == pin) return;
    _selectedPin = pin;
    _safeNotify();
  }

  /// Menutup kartu ringkas pin petani yang sedang aktif.
  void clearSelectedPin() {
    if (_selectedPin == null) return;
    _selectedPin = null;
    _safeNotify();
  }

  /// Meminta posisi GPS pembeli untuk tombol "Lokasi saya".
  /// Jika sebelumnya GPS belum tersedia dan kini berhasil didapat, daftar pin
  /// ikut diperbarui agar informasi jarak terisi.
  Future<(LocationStatus, LatLng?)> moveToMyLocation() async {
    if (_isLocating) {
      return (_locationStatus ?? LocationStatus.denied, _buyerPosition);
    }

    final version = ++_requestVersion;
    final hadBuyerPosition = _buyerPosition != null;
    _isLocating = true;
    _safeNotify();

    try {
      final (status, position) = await _resolveLocation();
      if (_isDisposed || version != _requestVersion) {
        return (status, position);
      }

      _locationStatus = status;
      _buyerPosition = position;

      if (!hadBuyerPosition && position != null) {
        try {
          final items = await _catalogRepository.fetchFarmerMap(
            lat: position.latitude,
            lng: position.longitude,
          );
          if (!_isDisposed && version == _requestVersion) {
            _applyPins(items);
            _error = null;
          }
        } on Object {
          // Kamera tetap dapat berpindah ke posisi pembeli walau penyegaran jarak gagal.
        }
      }

      return (status, position);
    } finally {
      if (!_isDisposed) {
        _isLocating = false;
        _safeNotify();
      }
    }
  }

  /// Menjalankan aksi tombol pada banner GPS sesuai status izin/layanan (LK-06).
  Future<void> requestLocationOrOpenSettings() async {
    if (_locationStatus == LocationStatus.serviceDisabled) {
      await _locationService.openLocationSettings();
      return;
    }
    if (_locationStatus == LocationStatus.deniedForever) {
      await _locationService.openAppSettings();
      return;
    }

    final version = ++_requestVersion;
    final (status, position) = await _resolveLocation();
    if (_isDisposed || version != _requestVersion) return;

    _locationStatus = status;
    _buyerPosition = position;

    if (status == LocationStatus.granted) {
      await _loadMap(updateLocation: false);
    } else {
      _safeNotify();
    }
  }

  Future<bool> openLocationSettings() =>
      _locationService.openLocationSettings();

  Future<bool> openAppSettings() => _locationService.openAppSettings();

  Future<void> _loadMap({required bool updateLocation}) async {
    final version = ++_requestVersion;
    _isLoading = true;
    _error = null;
    _safeNotify();

    try {
      var position = _buyerPosition;
      if (updateLocation) {
        final (status, resolvedPosition) = await _resolveLocation();
        if (_isDisposed || version != _requestVersion) return;
        _locationStatus = status;
        _buyerPosition = resolvedPosition;
        position = resolvedPosition;
      }

      final items = await _catalogRepository.fetchFarmerMap(
        lat: position?.latitude,
        lng: position?.longitude,
      );
      if (_isDisposed || version != _requestVersion) return;

      _applyPins(items);
    } catch (e) {
      if (_isDisposed || version != _requestVersion) return;
      _error = e;
    } finally {
      if (!_isDisposed && version == _requestVersion) {
        _isLoading = false;
        _safeNotify();
      }
    }
  }

  Future<(LocationStatus, LatLng?)> _resolveLocation() async {
    final status = await _locationService.requestAccess();
    if (status != LocationStatus.granted) {
      return (status, null);
    }
    final position = await _locationService.currentPosition();
    return (status, position);
  }

  void _applyPins(List<FarmerMapPin> items) {
    _pins = List<FarmerMapPin>.unmodifiable(items);
    _avatarUrls = Map<String, String?>.unmodifiable({
      for (final pin in items)
        pin.farmerId: _catalogRepository.avatarUrl(pin.farmerAvatarPath),
    });

    final selectedId = _selectedPin?.farmerId;
    if (selectedId == null) return;

    FarmerMapPin? updatedSelected;
    for (final pin in items) {
      if (pin.farmerId == selectedId) {
        updatedSelected = pin;
        break;
      }
    }
    _selectedPin = updatedSelected;
  }

  void _safeNotify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}
