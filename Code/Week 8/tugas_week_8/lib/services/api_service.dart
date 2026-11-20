import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../config/nim_config.dart';

class ApiService {
  ApiService._();

  static const String _fileName = 'users.json';

  /// Cache untuk platform web (tanpa akses file).
  static List<Map<String, dynamic>>? _memory;

  /// Data awal. Selalu disalin sebelum dipakai agar tidak ikut berubah.
  static const List<Map<String, dynamic>> _defaultUsers = [
    {'id': 1, 'name': 'Budi Santoso', 'email': 'budi.santoso@example.com', 'city': 'Jakarta'},
    {'id': 2, 'name': 'Siti Aminah', 'email': 'siti.aminah@example.com', 'city': 'Bandung'},
    {'id': 3, 'name': 'Agus Wijaya', 'email': 'agus.wijaya@example.com', 'city': 'Surabaya'},
    {'id': 4, 'name': 'Dewi Lestari', 'email': 'dewi.lestari@example.com', 'city': 'Yogyakarta'},
    {'id': 5, 'name': 'Rizky Pratama', 'email': 'rizky.pratama@example.com', 'city': 'Medan'},
  ];

  static List<Map<String, dynamic>> _copyDefaults() =>
      _defaultUsers.map((e) => Map<String, dynamic>.from(e)).toList();

  // ==========================================
  // STORAGE (file JSON)
  // ==========================================

  static Future<File> _file() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}${Platform.pathSeparator}$_fileName');
  }

  static Future<List<Map<String, dynamic>>> _read() async {
    if (kIsWeb) {
      return _memory ??= _copyDefaults();
    }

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
      // File rusak atau formatnya salah: kembalikan ke data awal.
      final initial = _copyDefaults();
      await _write(initial);
      return initial;
    }
  }

  static Future<void> _write(List<Map<String, dynamic>> users) async {
    if (kIsWeb) {
      _memory = users;
      return;
    }

    final file = await _file();
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(users),
      flush: true,
    );
  }

  static int _indexOf(List<Map<String, dynamic>> users, int id) =>
      users.indexWhere((u) => u['id'] == id);

  static Exception _notFound(int id) =>
      Exception('Pengguna dengan ID $id tidak ditemukan');

  // ==========================================
  // INFO FILE
  // ==========================================

  /// Lokasi file JSON, untuk ditampilkan di dialog.
  static Future<String> getJsonFilePath() async {
    if (kIsWeb) {
      return 'Memori sementara (Flutter Web tidak mendukung file lokal)';
    }
    return (await _file()).path;
  }

  /// Kembalikan isi file ke data awal.
  static Future<void> resetToDefault() async {
    await _write(_copyDefaults());
  }

  // ==========================================
  // GET
  // ==========================================

  /// GET semua pengguna.
  static Future<List<dynamic>> getUsers() async {
    return await _read();
  }

  /// GET satu pengguna berdasarkan ID.
  static Future<Map<String, dynamic>> getUser(int id) async {
    final users = await _read();
    final index = _indexOf(users, id);
    if (index == -1) throw _notFound(id);
    return users[index];
  }

  // ==========================================
  // POST
  // ==========================================

  /// POST pengguna baru dengan ID dari NIM (1499 + N).
  static Future<Map<String, dynamic>> createUser(
    String name,
    String email, {
    String city = '',
  }) async {
    final users = await _read();
    const id = NimConfig.userId;

    if (_indexOf(users, id) != -1) {
      throw Exception(
        'User dengan ID $id sudah ada. Hapus (DELETE) dulu atau gunakan PUT/PATCH.',
      );
    }

    final user = <String, dynamic>{
      'id': id,
      'name': name,
      'email': email,
      'city': city,
    };

    users.add(user);
    await _write(users);
    return user;
  }

  // ==========================================
  // PUT
  // ==========================================

  /// PUT: ganti nama dan email pengguna.
  static Future<Map<String, dynamic>> updateUser(
    int id,
    String name,
    String email,
  ) async {
    final users = await _read();
    final index = _indexOf(users, id);
    if (index == -1) throw _notFound(id);

    users[index]['name'] = name;
    users[index]['email'] = email;

    await _write(users);
    return users[index];
  }

  // ==========================================
  // PATCH
  // ==========================================

  static const String patchSuffix = ' - Flutter Developer';

  /// PATCH: tambahkan teks " - Flutter Developer" di belakang nama.
  static Future<Map<String, dynamic>> patchUser(int id) async {
    final users = await _read();
    final index = _indexOf(users, id);
    if (index == -1) throw _notFound(id);

    final current = (users[index]['name'] ?? '').toString();
    if (!current.endsWith(patchSuffix)) {
      users[index]['name'] = '$current$patchSuffix';
    }

    await _write(users);
    return users[index];
  }

  // ==========================================
  // DELETE
  // ==========================================

  /// DELETE: hapus pengguna. Mengembalikan true jika berhasil dihapus.
  static Future<bool> deleteUser(int id) async {
    final users = await _read();
    final index = _indexOf(users, id);
    if (index == -1) return false;

    users.removeAt(index);
    await _write(users);
    return true;
  }
}