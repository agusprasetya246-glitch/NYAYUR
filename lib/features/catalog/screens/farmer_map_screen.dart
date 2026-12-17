import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/services/location_status.dart';
import 'package:nyayur/core/theme/app_spacing.dart';
import 'package:nyayur/core/widgets/distance_text.dart';
import 'package:nyayur/core/widgets/empty_view.dart';
import 'package:nyayur/core/widgets/error_view.dart';
import 'package:nyayur/core/widgets/loading_view.dart';
import 'package:nyayur/core/widgets/osm_tile_layer.dart';
import 'package:nyayur/features/catalog/models/farmer_map_pin.dart';
import 'package:nyayur/features/catalog/providers/farmer_map_provider.dart';
import 'package:nyayur/features/catalog/screens/farmer_store_screen.dart';

/// Layar S12 Peta Petani Terdekat untuk melihat sebaran lokasi pengambilan
/// petani yang memiliki produk tersedia di sekitar pembeli.
class FarmerMapScreen extends StatefulWidget {
  const FarmerMapScreen({
    super.key,
    this.onOpenFarmerStore,
    this.imageProviderBuilder,
    this.errorTileCallback,
  });

  final void Function(String farmerId)? onOpenFarmerStore;

  /// Alternatif penyedia gambar untuk pengujian tanpa akses jaringan.
  final ImageProvider? Function(String url)? imageProviderBuilder;

  /// Callback tambahan saat ubin peta gagal dimuat.
  final ErrorTileCallBack? errorTileCallback;

  @override
  State<FarmerMapScreen> createState() => _FarmerMapScreenState();
}

class _FarmerMapScreenState extends State<FarmerMapScreen> {
  final MapController _mapController = MapController();
  bool _mapReady = false;
  bool _tileError = false;
  int _tileVersion = 0;

  @override
  void initState() {
    super.initState();
    final provider = context.read<FarmerMapProvider?>();
    if (provider != null) {
      Future.microtask(provider.load);
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _handleBannerAction(FarmerMapProvider provider) async {
    final hadBuyerPosition = provider.buyerPosition != null;
    await provider.requestLocationOrOpenSettings();
    if (!mounted) return;
    final newPosition = provider.buyerPosition;
    if (!hadBuyerPosition && newPosition != null && _mapReady) {
      _mapController.move(newPosition, FarmerMapProvider.localZoom);
    }
  }

  Future<void> _handleMyLocation(FarmerMapProvider provider) async {
    final (status, position) = await provider.moveToMyLocation();
    if (!mounted) return;

    if (position != null) {
      if (_mapReady) {
        _mapController.move(position, FarmerMapProvider.localZoom);
      }
      return;
    }

    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    switch (status) {
      case LocationStatus.serviceDisabled:
        messenger.showSnackBar(
          SnackBar(
            content: const Text(
              'GPS mati. Aktifkan GPS untuk melihat posisi Anda.',
            ),
            action: SnackBarAction(
              label: 'Pengaturan',
              onPressed: provider.openLocationSettings,
            ),
          ),
        );
      case LocationStatus.deniedForever:
        messenger.showSnackBar(
          SnackBar(
            content: const Text('Izin lokasi ditolak permanen.'),
            action: SnackBarAction(
              label: 'Pengaturan',
              onPressed: provider.openAppSettings,
            ),
          ),
        );
      case LocationStatus.denied:
        messenger.showSnackBar(
          const SnackBar(content: Text('Izin lokasi ditolak.')),
        );
      case LocationStatus.granted:
        messenger.showSnackBar(
          const SnackBar(content: Text('Posisi GPS belum ditemukan.')),
        );
    }
  }

  Future<void> _openFarmerStore(
    String farmerId,
    FarmerMapProvider provider,
  ) async {
    final onOpenFarmerStore = widget.onOpenFarmerStore;
    if (onOpenFarmerStore != null) {
      onOpenFarmerStore(farmerId);
      return;
    }

    final router = GoRouter.maybeOf(context);
    if (router != null) {
      await router.push(AppRoutes.farmerStore.replaceFirst(':id', farmerId));
    } else {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => FarmerStoreScreen(farmerId: farmerId),
        ),
      );
    }
    if (!mounted) return;
    await provider.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FarmerMapProvider?>();

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: const Text('Peta Petani Terdekat')),
      body: _buildBody(context, provider),
    );
  }

  Widget _buildBody(BuildContext context, FarmerMapProvider? provider) {
    if (provider == null) {
      return const EmptyView(
        message: 'Belum ada petani dengan produk tersedia',
      );
    }

    if (provider.isLoading && provider.pins.isEmpty) {
      _mapReady = false;
      return const LoadingView();
    }

    if (provider.error != null && provider.pins.isEmpty) {
      _mapReady = false;
      return ErrorView(error: provider.error!, onRetry: provider.refresh);
    }

    if (provider.pins.isEmpty) {
      _mapReady = false;
      return Column(
        children: [
          if (provider.showLocationBanner)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: _LocationBanner(
                status: provider.locationStatus!,
                onAction: () => _handleBannerAction(provider),
              ),
            ),
          const Expanded(
            child: EmptyView(
              message: 'Belum ada petani dengan produk tersedia',
            ),
          ),
        ],
      );
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final buyerPosition = provider.buyerPosition;
    final pins = provider.pins;
    final selectedPin = provider.selectedPin;

    final pinCoordinates = <LatLng>[for (final pin in pins) pin.position];
    final CameraFit? initialCameraFit = buyerPosition == null
        ? CameraFit.coordinates(
            coordinates: pinCoordinates,
            padding: const EdgeInsets.all(48),
            maxZoom: FarmerMapProvider.localZoom,
          )
        : null;

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: buyerPosition ?? pinCoordinates.first,
            initialZoom: FarmerMapProvider.localZoom,
            initialCameraFit: initialCameraFit,
            onMapReady: () => _mapReady = true,
            onTap: (_, _) => provider.clearSelectedPin(),
          ),
          children: [
            OsmTileLayer(
              key: ValueKey<int>(_tileVersion),
              errorTileCallback: (tile, error, stackTrace) {
                widget.errorTileCallback?.call(tile, error, stackTrace);
                if (!_tileError && mounted) {
                  setState(() => _tileError = true);
                }
              },
            ),
            MarkerLayer(
              markers: [
                if (buyerPosition != null)
                  Marker(
                    key: const ValueKey<String>('buyer-position-marker'),
                    point: buyerPosition,
                    width: 36,
                    height: 36,
                    child: Tooltip(
                      message: 'Posisi Anda',
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: colorScheme.primary,
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          Icons.my_location,
                          size: 20,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                for (final pin in pins)
                  Marker(
                    key: ValueKey<String>('farmer-pin-${pin.farmerId}'),
                    point: pin.position,
                    width: 48,
                    height: 48,
                    alignment: Alignment.topCenter,
                    child: Semantics(
                      button: true,
                      label: 'Pin ${pin.farmerName}',
                      child: GestureDetector(
                        onTap: () => provider.selectPin(pin),
                        child: Icon(
                          Icons.location_on,
                          size: selectedPin?.farmerId == pin.farmerId ? 44 : 38,
                          color: selectedPin?.farmerId == pin.farmerId
                              ? colorScheme.tertiary
                              : colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        Align(
          alignment: Alignment.topCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (provider.showLocationBanner)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: _LocationBanner(
                    status: provider.locationStatus!,
                    onAction: () => _handleBannerAction(provider),
                  ),
                ),
              if (_tileError)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.sm,
                    AppSpacing.xs,
                    AppSpacing.sm,
                    0,
                  ),
                  child: _TileErrorBanner(
                    onRetry: () => setState(() {
                      _tileError = false;
                      _tileVersion++;
                    }),
                  ),
                ),
            ],
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            // Memberi ruang di atas baris atribusi OpenStreetMap di bagian bawah peta.
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.xs,
              AppSpacing.sm,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                FilledButton.tonalIcon(
                  onPressed: provider.isLocating
                      ? null
                      : () => _handleMyLocation(provider),
                  icon: provider.isLocating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.gps_fixed),
                  label: const Text('Lokasi saya'),
                ),
                if (selectedPin != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  _FarmerPinCard(
                    pin: selectedPin,
                    avatarUrl: provider.selectedPinAvatarUrl,
                    imageProviderBuilder: widget.imageProviderBuilder,
                    onViewStore: () =>
                        _openFarmerStore(selectedPin.farmerId, provider),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _LocationBanner extends StatelessWidget {
  const _LocationBanner({required this.status, required this.onAction});

  final LocationStatus status;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final actionLabel = status == LocationStatus.denied
        ? 'Izinkan'
        : 'Buka Pengaturan';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      child: Material(
        elevation: 1,
        color: colorScheme.secondaryContainer,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          child: Row(
            children: [
              Icon(
                Icons.location_off_outlined,
                color: colorScheme.onSecondaryContainer,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  'Aktifkan GPS untuk melihat jarak dan petani terdekat',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSecondaryContainer,
                  ),
                ),
              ),
              TextButton(onPressed: onAction, child: Text(actionLabel)),
            ],
          ),
        ),
      ),
    );
  }
}

class _TileErrorBanner extends StatelessWidget {
  const _TileErrorBanner({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      elevation: 1,
      color: colorScheme.errorContainer,
      borderRadius: const BorderRadius.all(Radius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 4,
        ),
        child: Row(
          children: [
            Icon(
              Icons.map_outlined,
              size: 18,
              color: colorScheme.onErrorContainer,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                'Peta gagal dimuat',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onErrorContainer,
                ),
              ),
            ),
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
          ],
        ),
      ),
    );
  }
}

class _FarmerPinCard extends StatelessWidget {
  const _FarmerPinCard({
    required this.pin,
    required this.avatarUrl,
    required this.onViewStore,
    this.imageProviderBuilder,
  });

  final FarmerMapPin pin;
  final String? avatarUrl;
  final VoidCallback onViewStore;
  final ImageProvider? Function(String url)? imageProviderBuilder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final trimmedName = pin.farmerName.trim();
    final initial = trimmedName.isEmpty ? '?' : trimmedName[0].toUpperCase();
    final url = avatarUrl;
    final customAvatar = url == null ? null : imageProviderBuilder?.call(url);
    final ImageProvider? backgroundImage =
        customAvatar ?? (url == null ? null : NetworkImage(url));

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: colorScheme.primaryContainer,
              foregroundColor: colorScheme.onPrimaryContainer,
              backgroundImage: backgroundImage,
              onBackgroundImageError: backgroundImage == null
                  ? null
                  : (_, _) {},
              child: backgroundImage == null ? Text(initial) : null,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pin.farmerName,
                    style: theme.textTheme.titleSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (pin.distanceKm != null) DistanceText(pin.distanceKm),
                      Text(
                        '${pin.productCount} produk tersedia',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            FilledButton(
              onPressed: onViewStore,
              child: const Text('Lihat Toko'),
            ),
          ],
        ),
      ),
    );
  }
}
