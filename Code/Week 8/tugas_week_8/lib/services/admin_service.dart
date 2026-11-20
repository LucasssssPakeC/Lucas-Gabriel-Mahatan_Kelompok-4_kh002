import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../config/nim_config.dart';
import '../models/admin.dart';

/// Service untuk data Admin: GET (semua / satu) dan DELETE.
/// Data disimpan di file `admins.json` (di web: memori sementara).
class AdminService {
  AdminService._();

  static const String _fileName = 'admins.json';

  static List<Map<String, dynamic>>? _memory;

  /// Data awal, termasuk Admin dengan ID dari NIM (792 + N).
  static final List<Map<String, dynamic>> _defaultAdmins = [
    {'id': 1, 'name': 'Andi Kurniawan', 'email': 'andi.kurniawan@example.com', 'department': 'IT Support'},
    {'id': 2, 'name': 'Maya Putri', 'email': 'maya.putri@example.com', 'department': 'Keuangan'},
    {'id': 3, 'name': 'Hendra Saputra', 'email': 'hendra.saputra@example.com', 'department': 'Akademik'},
    {'id': NimConfig.adminId, 'name': 'Admin Praktikum', 'email': 'admin.praktikum@example.com', 'department': 'Teknologi Informasi'},
  ];

  static List<Map<String, dynamic>> _copyDefaults() =>
      _defaultAdmins.map((e) => Map<String, dynamic>.from(e)).toList();

  // ---------- storage ----------

  static Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}${Platform.pathSeparator}$_fileName');
  }

  static Future<List<Map<String, dynamic>>> _read() async {
    if (kIsWeb) return _memory ??= _copyDefaults();

    final file = await _file();
    if (!await file.exists()) {
      final initial = _copyDefaults();
      await _write(initial);
      return initial;
    }

    try {
      final decoded = jsonDecode(await file.readAsString());
      return (decoded as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      final initial = _copyDefaults();
      await _write(initial);
      return initial;
    }
  }

  static Future<void> _write(List<Map<String, dynamic>> admins) async {
    if (kIsWeb) {
      _memory = admins;
      return;
    }
    final file = await _file();
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(admins),
      flush: true,
    );
  }

  static int _indexOf(List<Map<String, dynamic>> admins, int id) =>
      admins.indexWhere((a) => a['id'] == id);

  // ---------- info ----------

  static Future<void> resetToDefault() async {
    await _write(_copyDefaults());
  }

  // ---------- GET ----------

  /// GET semua Admin.
  static Future<List<Admin>> getAdmins() async {
    final admins = await _read();
    return admins.map(Admin.fromJson).toList();
  }

  /// GET satu Admin berdasarkan ID.
  static Future<Admin> getAdmin(int id) async {
    final admins = await _read();
    final index = _indexOf(admins, id);
    if (index == -1) {
      throw Exception('Admin dengan ID $id tidak ditemukan');
    }
    return Admin.fromJson(admins[index]);
  }

  // ---------- DELETE ----------

  /// DELETE Admin berdasarkan ID. Mengembalikan true jika berhasil.
  static Future<bool> deleteAdmin(int id) async {
    final admins = await _read();
    final index = _indexOf(admins, id);
    if (index == -1) return false;

    admins.removeAt(index);
    await _write(admins);
    return true;
  }
}
