import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../models/admin.dart';
import '../models/user_model.dart';
import '../services/admin_service.dart';
import '../services/api_service.dart';

String _cleanError(Object e) => e.toString().replaceFirst('Exception: ', '');

// ==========================================
// DETAIL USER (berdasarkan ID)
// ==========================================

class UserDetailScreen extends StatelessWidget {
  final int id;

  const UserDetailScreen({super.key, required this.id});

  Future<User> _load() async =>
      User.fromJson(await ApiService.getUser(id));

  @override
  Widget build(BuildContext context) {
    final language = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text('${language.detailTitle} #$id'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<User>(
        future: _load(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ErrorView(message: _cleanError(snapshot.error!));
          }

          final user = snapshot.data!;
          return _DetailCard(
            initial: user.name,
            title: user.name,
            rows: [
              _DetailRow(Icons.numbers, 'ID', '${user.id}'),
              _DetailRow(Icons.email, language.email, user.email),
              _DetailRow(Icons.location_city, language.city,
                  user.city.isEmpty ? '-' : user.city),
            ],
          );
        },
      ),
    );
  }
}

// ==========================================
// DETAIL ADMIN (berdasarkan ID) + HAPUS
// ==========================================

class AdminDetailScreen extends StatelessWidget {
  final int id;

  const AdminDetailScreen({super.key, required this.id});

  Future<void> _delete(BuildContext context) async {
    final confirmed = await confirmDeleteAdmin(context, 'Admin #$id');
    if (confirmed != true) return;

    final success = await AdminService.deleteAdmin(id);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success
            ? 'Admin dengan ID $id berhasil dihapus'
            : 'Gagal menghapus: Admin dengan ID $id tidak ditemukan'),
      ),
    );
    if (success) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Detail Admin #$id'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<Admin>(
        future: AdminService.getAdmin(id),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _ErrorView(message: _cleanError(snapshot.error!));
          }

          final admin = snapshot.data!;
          return _DetailCard(
            initial: admin.name,
            title: admin.name,
            rows: [
              _DetailRow(Icons.numbers, 'ID', '${admin.id}'),
              _DetailRow(Icons.email, 'Email', admin.email),
              _DetailRow(Icons.apartment, 'Departemen', admin.department),
            ],
            footer: SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => _delete(context),
                icon: const Icon(Icons.delete),
                label: const Text('Hapus Admin'),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Dialog konfirmasi hapus Admin (dipakai di daftar dan di detail).
Future<bool?> confirmDeleteAdmin(BuildContext context, String label) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Hapus Admin?'),
      content: Text('Apakah Anda yakin ingin menghapus $label?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
}

// ==========================================
// WIDGET BANTU
// ==========================================

class _DetailRow {
  final IconData icon;
  final String label;
  final String value;

  const _DetailRow(this.icon, this.label, this.value);
}

class _DetailCard extends StatelessWidget {
  final String initial;
  final String title;
  final List<_DetailRow> rows;
  final Widget? footer;

  const _DetailCard({
    required this.initial,
    required this.title,
    required this.rows,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: CircleAvatar(
            radius: 36,
            backgroundColor: Colors.blue.shade100,
            child: Text(
              initial.isEmpty ? '?' : initial[0].toUpperCase(),
              style: const TextStyle(
                fontSize: 30,
                color: Colors.blue,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 20),
        Card(
          child: Column(
            children: [
              for (final row in rows)
                ListTile(
                  leading: Icon(row.icon, color: Colors.blue),
                  title: Text(row.label,
                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  subtitle: Text(
                    row.value,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
            ],
          ),
        ),
        if (footer != null) ...[const SizedBox(height: 20), footer!],
      ],
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;

  const _ErrorView({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 50),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
