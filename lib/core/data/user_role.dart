/// Peran pengguna (AK-04). Nilai database `user_role` sama dengan [name];
/// baca dengan `UserRole.values.byName(value)`.
enum UserRole {
  farmer('Petani'),
  buyer('Pembeli');

  const UserRole(this.label);

  final String label;
}
