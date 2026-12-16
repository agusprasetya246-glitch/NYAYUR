import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:nyayur/core/data/user_role.dart';
import 'package:nyayur/core/router/app_routes.dart';
import 'package:nyayur/core/theme/app_spacing.dart';
import 'package:nyayur/core/utils/validators.dart';

import '../providers/auth_provider.dart';

/// S02 Register. Setelah berhasil, pengguna langsung masuk dan router
/// mengarahkan petani ke S08 dan pembeli ke S09.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  UserRole? _role;
  var _obscure = true;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = context.read<AuthProvider>();
    if (auth.busy || !_formKey.currentState!.validate()) return;
    final error = await auth.signUp(
      role: _role!,
      fullName: _name.text,
      phone: _phone.text,
      email: _email.text,
      password: _password.text,
    );
    if (mounted) setState(() => _error = error);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final busy = context.watch<AuthProvider>().busy;
    final emailTaken = _error == AuthProvider.emailTakenMessage;

    return Scaffold(
      appBar: AppBar(title: const Text('Daftar')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FormField<UserRole>(
                  validator: (role) =>
                      role == null ? 'Peran wajib dipilih' : null,
                  builder: (field) => InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Daftar sebagai',
                      border: InputBorder.none,
                      errorText: field.errorText,
                    ),
                    child: SegmentedButton<UserRole>(
                      segments: [
                        for (final role in UserRole.values)
                          ButtonSegment(value: role, label: Text(role.label)),
                      ],
                      selected: {?field.value},
                      emptySelectionAllowed: true,
                      expandedInsets: EdgeInsets.zero,
                      onSelectionChanged: (selection) {
                        _role = selection.firstOrNull;
                        field.didChange(_role);
                      },
                    ),
                  ),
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
                  textInputAction: TextInputAction.next,
                  validator: validatePhone,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _email,
                  decoration: const InputDecoration(labelText: 'Email'),
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  validator: validateEmail,
                  forceErrorText: emailTaken ? _error : null,
                  onChanged: (_) {
                    if (emailTaken) setState(() => _error = null);
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  controller: _password,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    suffixIcon: IconButton(
                      tooltip: _obscure
                          ? 'Tampilkan password'
                          : 'Sembunyikan password',
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  textInputAction: TextInputAction.next,
                  validator: validateNewPassword,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextFormField(
                  obscureText: _obscure,
                  decoration: const InputDecoration(
                    labelText: 'Konfirmasi password',
                  ),
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _submit(),
                  validator: (value) => value == _password.text
                      ? null
                      : 'Konfirmasi password tidak sama',
                ),
                if (_error != null && !emailTaken) ...[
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
                  onPressed: busy ? null : _submit,
                  child: busy
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            semanticsLabel: 'Memproses',
                          ),
                        )
                      : const Text('Daftar'),
                ),
                const SizedBox(height: AppSpacing.xs),
                TextButton(
                  onPressed: busy ? null : () => context.go(AppRoutes.login),
                  child: const Text('Sudah punya akun? Masuk'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
