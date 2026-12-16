import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import 'package:nyayur/core/services/location_status.dart';
import 'package:nyayur/core/theme/app_spacing.dart';
import 'package:nyayur/core/utils/network_error.dart';
import 'package:nyayur/core/utils/validators.dart';
import 'package:nyayur/core/widgets/confirm_dialog.dart';
import 'package:nyayur/core/widgets/error_view.dart';
import 'package:nyayur/core/widgets/loading_view.dart';
import 'package:nyayur/core/widgets/osm_tile_layer.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';

import '../providers/pickup_location_provider.dart';

/// S08 Lokasi Pengambilan: peta interaktif dengan pin, patokan, dan jam
/// operasional petani (LK-01, LK-06, LK-07).
class PickupLocationScreen extends StatefulWidget {
  const PickupLocationScreen({super.key});

  @override
  State<PickupLocationScreen> createState() => _PickupLocationScreenState();
}

class _PickupLocationScreenState extends State<PickupLocationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _mapController = MapController();
  late final TextEditingController _landmarkController;
  late final TextEditingController _openingHoursController;

  bool _tileError = false;
  bool _draggingPin = false;
  int _tileVersion = 0;
  String? _pinError;

  @override
  void initState() {
    super.initState();
    final provider = context.read<PickupLocationProvider>();
    final farmerId = context.read<AuthProvider>().profile?.id;
    _landmarkController = TextEditingController(text: provider.landmark);
    _openingHoursController = TextEditingController(
      text: provider.openingHours,
    );

    if (farmerId != null) {
      Future.microtask(() async {
        await provider.load(farmerId);
        if (mounted) _syncControllers(provider);
      });
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    _landmarkController.dispose();
    _openingHoursController.dispose();
    super.dispose();
  }

  void _syncControllers(PickupLocationProvider provider) {
    if (_landmarkController.text != provider.landmark) {
      _landmarkController.text = provider.landmark;
    }
    if (_openingHoursController.text != provider.openingHours) {
      _openingHoursController.text = provider.openingHours;
    }
  }

  Future<void> _retryLoad(PickupLocationProvider provider) async {
    final farmerId = context.read<AuthProvider>().profile?.id;
    if (farmerId == null) return;
    await provider.load(farmerId, force: true);
    if (mounted) _syncControllers(provider);
  }

  Future<void> _moveToMyLocation(PickupLocationProvider provider) async {
    final (status, position) = await provider.moveToMyLocation();
    if (!mounted) return;
    if (position != null) {
      setState(() => _pinError = null);
      _mapController.move(position, PickupLocationProvider.localZoom);
      return;
    }
    switch (status) {
      case LocationStatus.serviceDisabled:
        _showLocationActionSnackBar(
          'GPS mati. Aktifkan GPS untuk memakai Lokasi saya.',
          'Pengaturan',
          provider.openLocationSettings,
        );
      case LocationStatus.deniedForever:
        _showLocationActionSnackBar(
          'Izin lokasi ditolak permanen.',
          'Pengaturan',
          provider.openAppSettings,
        );
      case LocationStatus.denied:
        _showMessage('Izin lokasi ditolak. Pilih lokasi langsung di peta.');
      case LocationStatus.granted:
        _showMessage('Posisi GPS tidak ditemukan. Geser pin secara manual.');
    }
  }

  void _showLocationActionSnackBar(
    String message,
    String actionLabel,
    Future<bool> Function() onPressed,
  ) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          action: SnackBarAction(label: actionLabel, onPressed: onPressed),
        ),
      );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _submit(PickupLocationProvider provider) async {
    final hasPin = provider.pin != null;
    setState(() {
      _pinError = hasPin ? null : 'Pasang pin lokasi pengambilan di peta';
    });
    final validForm = _formKey.currentState?.validate() ?? false;
    if (!hasPin || !validForm) return;

    final auth = context.read<AuthProvider>();
    final farmerId = auth.profile?.id;
    if (farmerId == null) return;

    final error = await provider.save(farmerId);
    if (!mounted) return;
    if (error != null) {
      _showMessage(
        isNetworkError(error)
            ? 'Tidak ada koneksi internet'
            : 'Gagal menyimpan lokasi, coba lagi',
      );
      return;
    }

    await auth.refreshProfile();
    if (!mounted) return;
    _showMessage('Lokasi pengambilan disimpan');
  }

  Future<void> _confirmDiscard(PickupLocationProvider provider) async {
    final discard = await ConfirmDialog.show(
      context,
      title: 'Buang perubahan?',
      message: 'Perubahan lokasi pengambilan belum disimpan.',
      confirmLabel: 'Buang',
    );
    if (!discard || !mounted) return;
    provider.discardChanges();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PickupLocationProvider>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return PopScope(
      canPop: !provider.hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard(provider);
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Lokasi Pengambilan')),
        body: _buildBody(context, provider, theme, colors),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    PickupLocationProvider provider,
    ThemeData theme,
    ColorScheme colors,
  ) {
    if (provider.loading) return const LoadingView();
    if (provider.error != null && !provider.initialized) {
      return ErrorView(
        error: provider.error!,
        onRetry: () => _retryLoad(provider),
      );
    }

    final pin = provider.pin;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Ketuk peta atau geser pin untuk menentukan titik pengambilan pesanan.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 260,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  children: [
                    FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        initialCenter: provider.initialCenter,
                        initialZoom: provider.initialZoom,
                        interactionOptions: InteractionOptions(
                          flags: _draggingPin
                              ? InteractiveFlag.none
                              : InteractiveFlag.all,
                        ),
                        onTap: (_, point) {
                          setState(() => _pinError = null);
                          provider.setPin(point);
                        },
                      ),
                      children: [
                        OsmTileLayer(
                          key: ValueKey(_tileVersion),
                          errorTileCallback: (_, _, _) {
                            if (!_tileError && mounted) {
                              setState(() => _tileError = true);
                            }
                          },
                        ),
                        if (pin != null)
                          MarkerLayer(
                            markers: [
                              Marker(
                                point: pin,
                                width: 48,
                                height: 48,
                                alignment: Alignment.topCenter,
                                child: _DraggablePin(
                                  pin: pin,
                                  color: colors.primary,
                                  onDragStart: () =>
                                      setState(() => _draggingPin = true),
                                  onDragEnd: () =>
                                      setState(() => _draggingPin = false),
                                  onDrag: (next) {
                                    if (_pinError != null) {
                                      setState(() => _pinError = null);
                                    }
                                    provider.setPin(next);
                                  },
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    if (_tileError)
                      Positioned(
                        top: AppSpacing.sm,
                        left: AppSpacing.sm,
                        right: AppSpacing.sm,
                        child: Material(
                          color: colors.errorContainer,
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: 4,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Peta gagal dimuat',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: colors.onErrorContainer,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => setState(() {
                                    _tileError = false;
                                    _tileVersion++;
                                  }),
                                  child: const Text('Coba lagi'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (_pinError != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                _pinError!,
                style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
              ),
            ],
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: provider.locating || provider.saving
                    ? null
                    : () => _moveToMyLocation(provider),
                icon: provider.locating
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
                label: const Text('Lokasi saya'),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _landmarkController,
              enabled: !provider.saving,
              decoration: const InputDecoration(
                labelText: 'Patokan atau alamat',
                hintText: 'Contoh: Depan balai desa, pagar hijau',
              ),
              maxLength: 200,
              textInputAction: TextInputAction.next,
              validator: validateLandmark,
              onChanged: provider.setLandmark,
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _openingHoursController,
              enabled: !provider.saving,
              decoration: const InputDecoration(
                labelText: 'Jam operasional',
                hintText: 'Contoh: Setiap hari 07.00–17.00',
              ),
              maxLength: 100,
              textInputAction: TextInputAction.done,
              validator: validateOpeningHours,
              onChanged: provider.setOpeningHours,
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: provider.saving ? null : () => _submit(provider),
              child: provider.saving
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: colors.onPrimary,
                      ),
                    )
                  : const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DraggablePin extends StatelessWidget {
  const _DraggablePin({
    required this.pin,
    required this.color,
    required this.onDragStart,
    required this.onDragEnd,
    required this.onDrag,
  });

  final LatLng pin;
  final Color color;
  final VoidCallback onDragStart;
  final VoidCallback onDragEnd;
  final ValueChanged<LatLng> onDrag;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      dragStartBehavior: DragStartBehavior.down,
      onPanDown: (_) => onDragStart(),
      onPanUpdate: (details) {
        final currentOffset = camera.latLngToScreenOffset(pin);
        onDrag(camera.screenOffsetToLatLng(currentOffset + details.delta));
      },
      onPanEnd: (_) => onDragEnd(),
      onPanCancel: onDragEnd,
      child: Icon(Icons.location_on, color: color, size: 40),
    );
  }
}
