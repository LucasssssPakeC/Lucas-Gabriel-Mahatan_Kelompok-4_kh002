/// Konfigurasi angka berdasarkan NIM.
///
/// NIM  : 20240801012
/// Tiga digit terakhir = 012, angka tengah digeser ke belakang -> 021
/// Jadi N = 21 (jika dosen memakai 012 tanpa digeser, ganti [n] menjadi 12).
class NimConfig {
  NimConfig._();

  static const String nim = '20240801012';
  static const int n = 21;

  /// ID User  = 1499 + N = 1520
  static const int userId = 1499 + n;

  /// ID Admin = 792 + N = 813
  static const int adminId = 792 + n;
}
