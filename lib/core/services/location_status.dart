/// Hasil pemeriksaan akses lokasi (LK-06); menentukan tombol di banner GPS.
enum LocationStatus {
  /// GPS aktif dan izin diberikan.
  granted,

  /// GPS perangkat mati: buka pengaturan lokasi.
  serviceDisabled,

  /// Izin ditolak, masih dapat diminta lagi.
  denied,

  /// Izin ditolak permanen: buka pengaturan aplikasi.
  deniedForever,
}
