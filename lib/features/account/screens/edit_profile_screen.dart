import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/core/theme/app_spacing.dart';
import 'package:nyayur/core/utils/validators.dart';
import 'package:nyayur/core/widgets/confirm_dialog.dart';
import 'package:nyayur/core/widgets/error_view.dart';
import 'package:nyayur/core/widgets/skeleton_detail.dart';

import '../models/profile.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';

/// S04 Edit Profil. Foto dan deskripsi toko khusus petani (AK-02); email dan
/// peran hanya ditampilkan (AK-04).
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  @override
  void initState() {
    super.initState();
    final provider = context.read<ProfileProvider>();
    // Biasanya profil sudah dimuat S03 sebelum S04 dibuka.
    if (provider.profile == null) Future.microtask(provider.load);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ProfileProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profil')),
      body: switch ((provider.error, provider.profile)) {
        (_, final profile?) => _EditProfileForm(profile: profile),
        (final error?, _) => ErrorView(error: error, onRetry: provider.load),
        _ => const SkeletonDetail(),
      },
    );
  }
}

class _EditProfileForm extends StatefulWidget {
  const _EditProfileForm({required this.profile});

  final Profile profile;

  @override
  State<_EditProfileForm> createState() => _EditProfileFormState();
}

class _EditProfileFormState extends State<_EditProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.fullName);
  late final _phone = TextEditingController(text: widget.profile.phone);
  late final _bio = TextEditingController(text: widget.profile.bio ?? '');
  Uint8List? _photo;
  String? _error;

  bool get _isFarmer => widget.profile.role == UserRole.farmer;

  bool get _hasChanges =>
      _photo != null ||
      _name.text != widget.profile.fullName ||
      _phone.text != widget.profile.phone ||
      _bio.text != (widget.profile.bio ?? '');

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final XFile? file;
    try {
      // Kompresi sama dengan foto produk (PR-04).
      file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1080,
        imageQuality: 80,
      );
    } on PlatformException catch (error) {
      if (error.code != 'camera_access_denied') rethrow;
      if (!mounted) return;
      final useGallery = await ConfirmDialog.show(
        context,
        title: 'Izin kamera ditolak',
        message: 'Foto tetap bisa dipilih dari galeri.',
        confirmLabel: 'Pilih dari galeri',
      );
      if (useGallery) await _pickPhoto(ImageSource.gallery);
      return;
    }
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (mounted) setState(() => _photo = bytes);
  }

  Future<void> _save() async {
    final provider = context.read<ProfileProvider>();
    final auth = context.read<AuthProvider>();
    if (provider.saving || !_formKey.currentState!.validate()) return;
    final error = await provider.save(
      fullName: _name.text,
      phone: _phone.text,
      bio: _bio.text,
      photo: _photo,
    );
    // Tetap dimuat ulang walau S04 sudah ditutup, agar profil di modul lain
    // ikut baru.
    if (error == null) await auth.refreshProfile();
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Profil disimpan')));
    Navigator.of(context).pop();
  }

  Future<void> _confirmDiscard() async {
    final discard = await ConfirmDialog.show(
      context,
      title: 'Buang perubahan?',
      message: 'Perubahan profil belum disimpan.',
      confirmLabel: 'Buang',
    );
    if (discard && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<ProfileProvider>();
    final saving = provider.saving;

    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmDiscard();
      },
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Form(
            key: _formKey,
            // Dibangun ulang agar PopScope tahu ada perubahan.
            onChanged: () => setState(() {}),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_isFarmer) ...[
                  _buildPhoto(provider.avatarUrl),
                  const SizedBox(height: AppSpacing.sm),
                ],
                TextFormField(
                  enabled: false,
                  initialValue: provider.email ?? '',
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  enabled: false,
                  initialValue: widget.profile.role.label,
                  decoration: const InputDecoration(labelText: 'Peran'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Nama'),
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: validateName,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _phone,
                  decoration: const InputDecoration(
                    labelText: 'Nomor HP',
                    hintText: '08…',
                  ),
                  keyboardType: TextInputType.phone,
                  textInputAction: _isFarmer
                      ? TextInputAction.next
                      : TextInputAction.done,
                  validator: validatePhone,
                ),
                if (_isFarmer) ...[
                  const SizedBox(height: AppSpacing.sm),
                  TextFormField(
                    controller: _bio,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi toko (opsional)',
                      alignLabelWithHint: true,
                    ),
                    keyboardType: TextInputType.multiline,
                    textCapitalization: TextCapitalization.sentences,
                    minLines: 3,
                    maxLines: 5,
                    validator: validateBio,
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    _error!,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                FilledButton(
                  onPressed: saving ? null : _save,
                  child: saving
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            semanticsLabel: 'Menyimpan',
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

  Widget _buildPhoto(String? avatarUrl) {
    final ImageProvider? image = switch ((_photo, avatarUrl)) {
      (final photo?, _) => MemoryImage(photo),
      (_, final url?) => NetworkImage(url),
      _ => null,
    };
    return Column(
      children: [
        CircleAvatar(
          radius: 48,
          foregroundImage: image,
          // Foto gagal dimuat (misalnya offline): ikon tetap tampil.
          onForegroundImageError: image == null ? null : (_, _) {},
          child: const Icon(Icons.person_outline, size: 48),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          children: [
            TextButton.icon(
              onPressed: () => _pickPhoto(ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Kamera'),
            ),
            TextButton.icon(
              onPressed: () => _pickPhoto(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Galeri'),
            ),
          ],
        ),
      ],
    );
  }
}
