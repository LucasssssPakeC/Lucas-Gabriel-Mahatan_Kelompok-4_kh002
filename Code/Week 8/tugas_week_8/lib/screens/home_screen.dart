import 'package:flutter/material.dart';

import '../config/nim_config.dart';
import '../l10n/app_localizations.dart';
import '../models/admin.dart';
import '../models/user_model.dart';
import '../services/admin_service.dart';
import '../services/api_service.dart';
import 'api_tester_screen.dart';
import 'detail_screens.dart';

class HomeScreen extends StatefulWidget {
  final Function(String) onLanguageChanged;

  const HomeScreen({super.key, required this.onLanguageChanged});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late Future<List<User>> futureUsers;
  late Future<List<Admin>> futureAdmins;

  bool get _isUserTab => _tabController.index == 0;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) setState(() {});
    });
    futureUsers = _loadUsers();
    futureAdmins = AdminService.getAdmins();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<List<User>> _loadUsers() async {
    final raw = await ApiService.getUsers();
    return raw
        .map((e) => User.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  void refreshData() {
    setState(() {
      futureUsers = _loadUsers();
      futureAdmins = AdminService.getAdmins();
    });
  }

  // ---------- aksi AppBar ----------

  Future<void> _showStorageInfo() async {
    final userPath = await ApiService.getJsonFilePath();
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Penyimpanan File JSON'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Data User (users.json) dan Admin (admins.json) tersimpan '
              'di folder berikut:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SelectableText(
              userPath,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                color: Colors.blueGrey,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  Future<void> _resetData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset Data?'),
        content: const Text(
          'Data User dan Admin akan dikembalikan ke daftar awal.',
        ),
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
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await ApiService.resetToDefault();
    await AdminService.resetToDefault();
    refreshData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Data berhasil di-reset ke data awal')),
      );
    }
  }

  Future<void> _openDetailById() async {
    final isUser = _isUserTab;
    final id = await showDialog<int>(
      context: context,
      builder: (ctx) => _IdDialog(
        title: isUser ? 'Detail User berdasarkan ID' : 'Detail Admin berdasarkan ID',
        initialId: isUser ? NimConfig.userId : NimConfig.adminId,
      ),
    );
    if (id == null || !mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            isUser ? UserDetailScreen(id: id) : AdminDetailScreen(id: id),
      ),
    );
    if (mounted) refreshData();
  }

  Future<void> _deleteAdmin(Admin admin) async {
    final confirmed = await confirmDeleteAdmin(
      context,
      '${admin.name} (ID ${admin.id})',
    );
    if (confirmed != true) return;

    final success = await AdminService.deleteAdmin(admin.id);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(success
            ? 'Admin ${admin.name} berhasil dihapus'
            : 'Gagal menghapus admin'),
      ),
    );
    refreshData();
  }

  // ---------- UI ----------

  @override
  Widget build(BuildContext context) {
    final language = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('API Method Tester'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            tooltip: 'Cari detail berdasarkan ID',
            onPressed: _openDetailById,
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'Lokasi File JSON',
            onPressed: _showStorageInfo,
          ),
          IconButton(
            icon: const Icon(Icons.restore),
            tooltip: 'Reset Data ke Awal',
            onPressed: _resetData,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.language),
            onSelected: widget.onLanguageChanged,
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'id', child: Text('Bahasa Indonesia')),
              PopupMenuItem(value: 'en', child: Text('English')),
            ],
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(icon: Icon(Icons.people), text: 'User'),
            Tab(icon: Icon(Icons.admin_panel_settings), text: 'Admin'),
          ],
        ),
      ),
      floatingActionButton: _isUserTab
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ApiTesterScreen(),
                  ),
                ).then((_) => refreshData());
              },
              icon: const Icon(Icons.api),
              label: const Text('Test API'),
            )
          : null,
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildUserTab(language),
          _buildAdminTab(language),
        ],
      ),
    );
  }

  Widget _buildUserTab(AppLocalizations language) {
    return FutureBuilder<List<User>>(
      future: futureUsers,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _errorView(language);
        }

        final users = snapshot.data ?? [];
        if (users.isEmpty) {
          return Center(child: Text(language.noData));
        }

        return RefreshIndicator(
          onRefresh: () async => refreshData(),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.blue.shade100,
                    child: Text(
                      user.name.isEmpty ? '?' : user.name[0],
                      style: const TextStyle(
                        color: Colors.blue,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    user.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text('ID ${user.id} • ${user.email}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => UserDetailScreen(id: user.id),
                      ),
                    ).then((_) => refreshData());
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildAdminTab(AppLocalizations language) {
    return FutureBuilder<List<Admin>>(
      future: futureAdmins,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return _errorView(language);
        }

        final admins = snapshot.data ?? [];
        if (admins.isEmpty) {
          return const Center(child: Text('Tidak ada data admin'));
        }

        return RefreshIndicator(
          onRefresh: () async => refreshData(),
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: admins.length,
            itemBuilder: (context, index) {
              final admin = admins[index];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.orange.shade100,
                    child: Icon(Icons.admin_panel_settings,
                        color: Colors.orange.shade800),
                  ),
                  title: Text(
                    admin.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                      'ID ${admin.id} • ${admin.department}\n${admin.email}'),
                  isThreeLine: true,
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    tooltip: 'Hapus admin',
                    onPressed: () => _deleteAdmin(admin),
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AdminDetailScreen(id: admin.id),
                      ),
                    ).then((_) => refreshData());
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _errorView(AppLocalizations language) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 50),
          const SizedBox(height: 12),
          Text(language.errorMessage),
          ElevatedButton(
            onPressed: refreshData,
            child: Text(language.retry),
          ),
        ],
      ),
    );
  }
}

/// Dialog input ID (memiliki controller sendiri agar aman di-dispose).
class _IdDialog extends StatefulWidget {
  final String title;
  final int initialId;

  const _IdDialog({required this.title, required this.initialId});

  @override
  State<_IdDialog> createState() => _IdDialogState();
}

class _IdDialogState extends State<_IdDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initialId.toString());

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => Navigator.pop(context, int.tryParse(_controller.text.trim()));

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(
          labelText: 'ID',
          border: OutlineInputBorder(),
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        ElevatedButton(onPressed: _submit, child: const Text('Cari')),
      ],
    );
  }
}
