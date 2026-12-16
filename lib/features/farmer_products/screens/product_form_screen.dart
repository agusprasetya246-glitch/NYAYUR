import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:nyayur/core/data/product_unit.dart';
import 'package:nyayur/core/theme/app_spacing.dart';
import 'package:nyayur/core/utils/network_error.dart';
import 'package:nyayur/core/utils/validators.dart';
import 'package:nyayur/core/widgets/confirm_dialog.dart';
import 'package:nyayur/core/widgets/error_view.dart';
import 'package:nyayur/core/widgets/loading_view.dart';
import 'package:nyayur/features/account/providers/auth_provider.dart';

import '../models/farmer_product.dart';
import '../models/product_form_photo.dart';
import '../providers/product_form_provider.dart';

class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.productId});

  final String? productId;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  Object? _identityError;

  @override
  void initState() {
    super.initState();
    final provider = context.read<ProductFormProvider>();
    final farmerId = context.read<AuthProvider>().profile?.id;
    if (farmerId == null) {
      _identityError = StateError('Sesi petani tidak tersedia');
    } else {
      Future.microtask(
        () => provider.load(farmerId: farmerId, productId: widget.productId),
      );
    }
  }

  Future<void> _retryLoad() async {
    final farmerId = context.read<AuthProvider>().profile?.id;
    if (farmerId == null) {
      setState(() => _identityError = StateError('Sesi petani tidak tersedia'));
      return;
    }
    setState(() => _identityError = null);
    await context.read<ProductFormProvider>().load(
      farmerId: farmerId,
      productId: widget.productId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductFormProvider>();
    final error = _identityError ?? provider.loadError;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.productId == null ? 'Tambah Produk' : 'Edit Produk'),
      ),
      body: _identityError != null
          ? ErrorView(error: error!, onRetry: _retryLoad)
          : provider.loading
          ? const LoadingView()
          : provider.loadError != null
          ? ErrorView(error: error!, onRetry: _retryLoad)
          : _ProductForm(
              key: ValueKey(widget.productId ?? 'new-product'),
              product: provider.product,
            ),
    );
  }
}

class _ProductForm extends StatefulWidget {
  const _ProductForm({super.key, required this.product});

  final FarmerProduct? product;

  @override
  State<_ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<_ProductForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name ?? '');
  late final _price = TextEditingController(
    text: widget.product?.price.toString() ?? '',
  );
  late final _unitNote = TextEditingController(
    text: widget.product?.unitNote ?? '',
  );
  late final _stock = TextEditingController(
    text: widget.product?.stock.toString() ?? '',
  );
  late final _description = TextEditingController(
    text: widget.product?.description ?? '',
  );
  int? _categoryId;
  ProductUnit? _unit;
  String? _photoError;
  bool _allowPopAfterSave = false;

  @override
  void initState() {
    super.initState();
    _categoryId = widget.product?.categoryId;
    _unit = widget.product?.unit;
  }

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _unitNote.dispose();
    _stock.dispose();
    _description.dispose();
    super.dispose();
  }

  bool _hasChanges(ProductFormProvider provider) {
    final product = widget.product;
    return _name.text != (product?.name ?? '') ||
        _categoryId != product?.categoryId ||
        _price.text != (product?.price.toString() ?? '') ||
        _unit != product?.unit ||
        _unitNote.text != (product?.unitNote ?? '') ||
        _stock.text != (product?.stock.toString() ?? '') ||
        _description.text != (product?.description ?? '') ||
        provider.isActive != (product?.isActive ?? true) ||
        provider.photosChanged;
  }

  Future<void> _pickPhoto(
    BuildContext context,
    ProductFormProvider provider,
    ImageSource source,
  ) async {
    if (provider.photos.length >= 3) return;
    final XFile? file;
    try {
      file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1080,
        imageQuality: 80,
      );
    } on PlatformException catch (error) {
      if (error.code != 'camera_access_denied') rethrow;
      if (!context.mounted) return;
      final useGallery = await ConfirmDialog.show(
        context,
        title: 'Izin kamera ditolak',
        message: 'Foto tetap bisa dipilih dari galeri.',
        confirmLabel: 'Pilih dari galeri',
      );
      if (useGallery && context.mounted) {
        await _pickPhoto(context, provider, ImageSource.gallery);
      }
      return;
    }
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (mounted) provider.addPhoto(bytes);
  }

  Future<void> _discard(ProductFormProvider provider) async {
    final discard = await ConfirmDialog.show(
      context,
      title: 'Buang perubahan?',
      message: 'Perubahan produk belum disimpan.',
      confirmLabel: 'Buang',
    );
    if (discard && mounted) Navigator.of(context).pop();
  }

  Future<void> _save(ProductFormProvider provider) async {
    if (provider.saving) return;
    final valid = _formKey.currentState!.validate();
    setState(() {
      _photoError = provider.photos.isEmpty ? 'Tambahkan minimal 1 foto' : null;
    });
    if (!valid ||
        provider.photos.isEmpty ||
        _categoryId == null ||
        _unit == null) {
      return;
    }

    final saved = await provider.save(
      categoryId: _categoryId!,
      name: _name.text,
      description: _description.text,
      price: int.parse(_price.text.trim()),
      unit: _unit!,
      unitNote: _unitNote.text,
      stock: int.parse(_stock.text.trim()),
    );
    if (saved && mounted) {
      setState(() => _allowPopAfterSave = true);
      await WidgetsBinding.instance.endOfFrame;
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProductFormProvider>();
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final saving = provider.saving;
    final photoLimitReached = provider.photos.length >= 3;

    return PopScope(
      canPop: _allowPopAfterSave || (!_hasChanges(provider) && !saving),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !saving && _hasChanges(provider)) {
          _discard(provider);
        }
      },
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Form(
            key: _formKey,
            onChanged: () => setState(() {}),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _photoStrip(context, provider, saving),
                if (_photoError != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    _photoError!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.error,
                    ),
                  ),
                ],
                Wrap(
                  alignment: WrapAlignment.center,
                  children: [
                    TextButton.icon(
                      onPressed: saving || photoLimitReached
                          ? null
                          : () => _pickPhoto(
                              context,
                              provider,
                              ImageSource.camera,
                            ),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const Text('Kamera'),
                    ),
                    TextButton.icon(
                      onPressed: saving || photoLimitReached
                          ? null
                          : () => _pickPhoto(
                              context,
                              provider,
                              ImageSource.gallery,
                            ),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Galeri'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _name,
                  enabled: !saving,
                  decoration: const InputDecoration(labelText: 'Nama produk'),
                  textCapitalization: TextCapitalization.sentences,
                  textInputAction: TextInputAction.next,
                  validator: validateName,
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<int>(
                  initialValue: _categoryId,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: [
                    for (final category in provider.categories)
                      DropdownMenuItem(
                        value: category.id,
                        child: Text(category.name),
                      ),
                  ],
                  onChanged: saving
                      ? null
                      : (value) => setState(() => _categoryId = value),
                  validator: (value) =>
                      value == null ? 'Kategori wajib dipilih' : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _price,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Harga per satuan (Rp)',
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.next,
                  validator: validatePrice,
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<ProductUnit>(
                  initialValue: _unit,
                  decoration: const InputDecoration(labelText: 'Satuan'),
                  items: [
                    for (final unit in ProductUnit.values)
                      DropdownMenuItem(value: unit, child: Text(unit.label)),
                  ],
                  onChanged: saving
                      ? null
                      : (value) => setState(() => _unit = value),
                  validator: (value) =>
                      value == null ? 'Satuan wajib dipilih' : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _unitNote,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Isi per satuan (opsional)',
                  ),
                  textInputAction: TextInputAction.next,
                  validator: validateUnitNote,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _stock,
                  enabled: !saving,
                  decoration: const InputDecoration(labelText: 'Stok'),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  textInputAction: TextInputAction.next,
                  validator: validateStock,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _description,
                  enabled: !saving,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi (opsional)',
                    alignLabelWithHint: true,
                  ),
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 3,
                  maxLines: 5,
                  validator: validateProductDescription,
                ),
                const SizedBox(height: AppSpacing.sm),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Aktif'),
                  value: provider.isActive,
                  onChanged: saving ? null : provider.setActive,
                ),
                if (provider.saveError != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    isNetworkError(provider.saveError!)
                        ? 'Tidak ada koneksi internet. Isian tetap tersimpan.'
                        : 'Gagal menyimpan produk. Isian tetap tersimpan.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.error,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  onPressed: saving ? null : () => _save(provider),
                  child: saving
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            semanticsLabel: 'Menyimpan produk',
                          ),
                        )
                      : const Text('Simpan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _photoStrip(
    BuildContext context,
    ProductFormProvider provider,
    bool saving,
  ) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      height: 104,
      child: provider.photos.isEmpty
          ? Center(
              child: Text(
                'Pilih 1–3 foto produk',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            )
          : ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: provider.photos.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
              itemBuilder: (context, index) {
                final photo = provider.photos[index];
                return _PhotoTile(
                  photo: photo,
                  index: index,
                  saving: saving,
                  onRemove: () => provider.removePhoto(index),
                  placeholderColor: colors.surfaceContainerHighest,
                  iconColor: colors.onSurfaceVariant,
                );
              },
            ),
    );
  }
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({
    required this.photo,
    required this.index,
    required this.saving,
    required this.onRemove,
    required this.placeholderColor,
    required this.iconColor,
  });

  final ProductFormPhoto photo;
  final int index;
  final bool saving;
  final VoidCallback onRemove;
  final Color placeholderColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    final ImageProvider<Object>? image = photo.bytes != null
        ? MemoryImage(photo.bytes!)
        : photo.url != null
        ? NetworkImage(photo.url!)
        : null;
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            width: 104,
            height: 104,
            child: image == null
                ? ColoredBox(
                    color: placeholderColor,
                    child: Icon(Icons.image_outlined, color: iconColor),
                  )
                : Image(
                    image: image,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => ColoredBox(
                      color: placeholderColor,
                      child: Icon(Icons.image_outlined, color: iconColor),
                    ),
                  ),
          ),
        ),
        Positioned(
          top: 0,
          right: 0,
          child: IconButton.filledTonal(
            tooltip: 'Hapus foto ${index + 1}',
            onPressed: saving ? null : onRemove,
            icon: const Icon(Icons.close, size: 18),
          ),
        ),
        if (index == 0)
          Positioned(
            left: 4,
            bottom: 4,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                shape: const StadiumBorder(),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: 2,
                ),
                child: Text(
                  'Utama',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
