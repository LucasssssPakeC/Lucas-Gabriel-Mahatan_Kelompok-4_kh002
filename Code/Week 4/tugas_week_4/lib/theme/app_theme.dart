import 'package:flutter/material.dart';

class AppTheme {
  // Tema aplikasi: hanya warna utama dan warna latar belakang.
  // Tidak ada textTheme / styling font sesuai ketentuan.
  static final ThemeData theme = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
    primaryColor: Colors.indigo,
    scaffoldBackgroundColor: Colors.indigo.shade50,
  );
}