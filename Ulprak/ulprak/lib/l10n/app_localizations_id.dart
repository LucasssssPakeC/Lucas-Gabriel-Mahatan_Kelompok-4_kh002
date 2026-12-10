// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get labEquipmentLending => 'Peminjaman Alat Laboratorium';

  @override
  String get borrowItem => 'Ajukan Peminjaman';

  @override
  String get delete => 'Hapus';

  @override
  String get equipmentName => 'Nama Alat';

  @override
  String get borrowerName => 'Nama Peminjam';

  @override
  String get loanStatus => 'Status Peminjaman';

  @override
  String get borrowed => 'Dipinjam';

  @override
  String get returned => 'Dikembalikan';

  @override
  String get location => 'Lokasi';

  @override
  String get darkMode => 'Mode Gelap';

  @override
  String get enterEquipmentName => 'Masukkan nama alat';

  @override
  String get enterBorrowerName => 'Masukkan nama peminjam';
}
