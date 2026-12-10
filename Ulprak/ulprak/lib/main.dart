import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'lab_loan.dart';
import 'l10n/app_localizations.dart';

const _nim = '20240801012';
const _nimSuffix = '012';
const _campusLatitude = -6.1754;
const _campusLongitude = 106.8272;

void main() => runApp(const MyApp());

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  ThemeMode _themeMode = ThemeMode.light;
  Locale _locale = const Locale('en');

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lab Equipment Lending',
      debugShowCheckedModeBanner: false,
      locale: _locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
      ),
      themeMode: _themeMode,
      home: LabLendingHome(
        themeMode: _themeMode,
        onThemeChanged: (dark) => setState(() {
          _themeMode = dark ? ThemeMode.dark : ThemeMode.light;
        }),
        locale: _locale,
        onLocaleChanged: (locale) => setState(() => _locale = locale),
      ),
    );
  }
}

class LabLendingHome extends StatefulWidget {
  const LabLendingHome({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
    required this.locale,
    required this.onLocaleChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<bool> onThemeChanged;
  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;

  @override
  State<LabLendingHome> createState() => _LabLendingHomeState();
}

class _LabLendingHomeState extends State<LabLendingHome> {
  int _selectedIndex = 0;
  bool _loading = false;
  List<LabLoan> _loans = [];

  @override
  void initState() {
    super.initState();
    _loadLoans();
  }

  Future<File> get _storageFile async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}${Platform.pathSeparator}lab_loans.json');
  }

  Future<void> _saveLoans() async {
    final file = await _storageFile;
    await file.writeAsString(
      jsonEncode(_loans.map((loan) => loan.toJson()).toList()),
    );
  }

  Future<void> _loadLoans() async {
    setState(() => _loading = true);
    try {
      final file = await _storageFile;
      if (await file.exists()) {
        final content = await file.readAsString();
        if (content.isNotEmpty) {
          final json = jsonDecode(content) as List<dynamic>;
          setState(() {
            _loans = json
                .map((item) => LabLoan.fromJson(item as Map<String, dynamic>))
                .toList();
          });
        }
      }
      if (_loans.isEmpty) await _fetchLoans();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _fetchLoans() async {
    try {
      final response = await http
          .get(
            Uri.parse('https://jsonplaceholder.typicode.com/albums?_limit=5'),
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as List<dynamic>;
        setState(() {
          _loans = json
              .take(5)
              .map((item) => LabLoan.fromJson(item as Map<String, dynamic>))
              .toList();
        });
        await _saveLoans();
      }
    } catch (_) {
      setState(() {
        _loans = const [
          LabLoan(
            id: 1,
            equipmentName: 'Router Mikrotik',
            borrowerName: 'Mahasiswa Lab 1',
            isReturned: false,
            latitude: _campusLatitude,
            longitude: _campusLongitude,
          ),
          LabLoan(
            id: 2,
            equipmentName: 'Projector',
            borrowerName: 'Mahasiswa Lab 2',
            isReturned: false,
            latitude: _campusLatitude,
            longitude: _campusLongitude,
          ),
          LabLoan(
            id: 3,
            equipmentName: 'Oscilloscope',
            borrowerName: 'Mahasiswa Lab 3',
            isReturned: true,
            latitude: _campusLatitude,
            longitude: _campusLongitude,
          ),
        ];
      });
      await _saveLoans();
    }
  }

  Future<void> _addLoan({
    required String equipmentName,
    required String borrowerName,
    required double latitude,
    required double longitude,
  }) async {
    setState(() => _loading = true);
    final payload = {
      'title': equipmentName,
      'borrowerName': borrowerName,
      'isReturned': false,
      'latitude': latitude,
      'longitude': longitude,
      'nim': _nim,
      'body': 'Catatan peminjaman NIM $_nim',
      'userId': 1,
    };
    LabLoan loan;
    try {
      final response = await http
          .post(
            Uri.parse('https://jsonplaceholder.typicode.com/albums'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 12));
      final id = response.statusCode >= 200 && response.statusCode < 300
          ? (jsonDecode(response.body)['id'] as int? ??
                DateTime.now().millisecondsSinceEpoch)
          : DateTime.now().millisecondsSinceEpoch;
      loan = LabLoan(
        id: id,
        equipmentName: equipmentName,
        borrowerName: borrowerName,
        isReturned: false,
        latitude: latitude,
        longitude: longitude,
      );
    } catch (_) {
      loan = LabLoan(
        id: DateTime.now().millisecondsSinceEpoch,
        equipmentName: equipmentName,
        borrowerName: borrowerName,
        isReturned: false,
        latitude: latitude,
        longitude: longitude,
      );
    }
    setState(() {
      _loans.insert(0, loan);
      _loading = false;
    });
    await _saveLoans();
  }

  Future<void> _deleteLoan(LabLoan loan) async {
    try {
      await http
          .delete(
            Uri.parse('https://jsonplaceholder.typicode.com/albums/${loan.id}'),
          )
          .timeout(const Duration(seconds: 8));
    } catch (_) {}
    setState(() => _loans.removeWhere((item) => item.id == loan.id));
    await _saveLoans();
  }

  void _updateStatus(LabLoan loan) {
    setState(() {
      final index = _loans.indexWhere((item) => item.id == loan.id);
      if (index >= 0) {
        _loans[index] = loan.copyWith(isReturned: !loan.isReturned);
      }
    });
    _saveLoans();
  }

  Future<Position?> _getLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return null;
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
  }

  void _openDetail(LabLoan loan) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LoanDetailPage(
          loan: loan,
          onStatusChanged: () => _updateStatus(loan),
          onDelete: () async {
            await _deleteLoan(loan);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final pages = [
      SplashPage(onEnter: () => setState(() => _selectedIndex = 1)),
      LoansPage(
        loans: _loans,
        loading: _loading,
        onDelete: _deleteLoan,
        onOpenDetail: _openDetail,
        onRefresh: _fetchLoans,
      ),
      AddLoanPage(
        loading: _loading,
        getLocation: _getLocation,
        onSubmit: _addLoan,
        onAdded: () => setState(() => _selectedIndex = 1),
      ),
      LoanDetailListPage(loans: _loans, onOpenDetail: _openDetail),
      StatisticsPage(
        loans: _loans,
        darkMode: widget.themeMode == ThemeMode.dark,
        onThemeChanged: widget.onThemeChanged,
        locale: widget.locale,
        onLocaleChanged: widget.onLocaleChanged,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('${l10n.labEquipmentLending} (#$_nimSuffix)'),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: l10n.darkMode,
            onPressed: () =>
                widget.onThemeChanged(widget.themeMode != ThemeMode.dark),
            icon: Icon(
              widget.themeMode == ThemeMode.dark
                  ? Icons.light_mode
                  : Icons.dark_mode,
            ),
          ),
        ],
      ),
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.list_alt), label: 'Loans'),
          NavigationDestination(icon: Icon(Icons.add_circle), label: 'Borrow'),
          NavigationDestination(icon: Icon(Icons.receipt), label: 'Details'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Stats'),
        ],
      ),
    );
  }
}

class SplashPage extends StatelessWidget {
  const SplashPage({super.key, required this.onEnter});
  final VoidCallback onEnter;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.science, size: 88, color: Colors.deepPurple),
            const SizedBox(height: 16),
            Text(
              l10n.labEquipmentLending,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text('Lucas Gabriel Mahatan'),
            const Text('NIM $_nim'),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onEnter,
              icon: const Icon(Icons.arrow_forward),
              label: const Text('Masuk ke Sistem Peminjaman'),
            ),
          ],
        ),
      ),
    );
  }
}

class LoansPage extends StatelessWidget {
  const LoansPage({
    super.key,
    required this.loans,
    required this.loading,
    required this.onDelete,
    required this.onOpenDetail,
    required this.onRefresh,
  });

  final List<LabLoan> loans;
  final bool loading;
  final ValueChanged<LabLoan> onDelete;
  final ValueChanged<LabLoan> onOpenDetail;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          FilledButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.add),
            label: Text(l10n.borrowItem),
          ),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          ...loans.map(
            (loan) => Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: Theme.of(context).colorScheme.outline),
              ),
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.devices)),
                title: Text(loan.equipmentName),
                subtitle: Text(
                  '${loan.borrowerName}\n${loan.isReturned ? l10n.returned : l10n.borrowed}',
                ),
                trailing: IconButton(
                  tooltip: l10n.delete,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => onDelete(loan),
                ),
                onTap: () => onOpenDetail(loan),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AddLoanPage extends StatefulWidget {
  const AddLoanPage({
    super.key,
    required this.loading,
    required this.getLocation,
    required this.onSubmit,
    required this.onAdded,
  });

  final bool loading;
  final Future<Position?> Function() getLocation;
  final Future<void> Function({
    required String equipmentName,
    required String borrowerName,
    required double latitude,
    required double longitude,
  })
  onSubmit;
  final VoidCallback onAdded;

  @override
  State<AddLoanPage> createState() => _AddLoanPageState();
}

class _AddLoanPageState extends State<AddLoanPage> {
  final _formKey = GlobalKey<FormState>();
  final _equipmentController = TextEditingController();
  final _borrowerController = TextEditingController();
  double _latitude = _campusLatitude;
  double _longitude = _campusLongitude;
  bool _locationTaken = false;

  @override
  void dispose() {
    _equipmentController.dispose();
    _borrowerController.dispose();
    super.dispose();
  }

  Future<void> _takeLocation() async {
    final position = await widget.getLocation();
    setState(() {
      if (position != null) {
        _latitude = position.latitude;
        _longitude = position.longitude;
      }
      _locationTaken = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            l10n.borrowItem,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _equipmentController,
            decoration: InputDecoration(
              labelText: l10n.equipmentName,
              hintText: l10n.enterEquipmentName,
              border: const OutlineInputBorder(),
            ),
            validator: (value) =>
                value == null || value.trim().isEmpty ? 'Required' : null,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _borrowerController,
            decoration: InputDecoration(
              labelText: l10n.borrowerName,
              hintText: l10n.enterBorrowerName,
              border: const OutlineInputBorder(),
            ),
            validator: (value) =>
                value == null || value.trim().isEmpty ? 'Required' : null,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _takeLocation,
            icon: const Icon(Icons.my_location),
            label: Text(
              _locationTaken
                  ? 'Location: $_latitude, $_longitude'
                  : 'Get Laboratory Location',
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: widget.loading
                ? null
                : () async {
                    if (!_formKey.currentState!.validate()) return;
                    await widget.onSubmit(
                      equipmentName: _equipmentController.text.trim(),
                      borrowerName: _borrowerController.text.trim(),
                      latitude: _latitude,
                      longitude: _longitude,
                    );
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Loan submitted successfully'),
                      ),
                    );
                    widget.onAdded();
                  },
            icon: const Icon(Icons.save),
            label: widget.loading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.borrowItem),
          ),
        ],
      ),
    );
  }
}

class LoanDetailListPage extends StatelessWidget {
  const LoanDetailListPage({
    super.key,
    required this.loans,
    required this.onOpenDetail,
  });

  final List<LabLoan> loans;
  final ValueChanged<LabLoan> onOpenDetail;

  @override
  Widget build(BuildContext context) {
    return loans.isEmpty
        ? const Center(child: Text('No loans'))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: loans.length,
            itemBuilder: (context, index) {
              final loan = loans[index];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.science),
                  title: Text(loan.equipmentName),
                  subtitle: Text(
                    '${loan.borrowerName}\n${loan.latitude}, ${loan.longitude}',
                  ),
                  onTap: () => onOpenDetail(loan),
                ),
              );
            },
          );
  }
}

class LoanDetailPage extends StatelessWidget {
  const LoanDetailPage({
    super.key,
    required this.loan,
    required this.onStatusChanged,
    required this.onDelete,
  });

  final LabLoan loan;
  final VoidCallback onStatusChanged;
  final Future<void> Function() onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: const Text('Loan Detail (#012)')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loan.equipmentName,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text('${l10n.borrowerName}: ${loan.borrowerName}'),
                Text('${l10n.location}: ${loan.latitude}, ${loan.longitude}'),
                Text(
                  '${l10n.loanStatus}: ${loan.isReturned ? l10n.returned : l10n.borrowed}',
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: onStatusChanged,
                  child: Text(loan.isReturned ? l10n.borrowed : l10n.returned),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    await onDelete();
                    if (context.mounted) Navigator.of(context).pop();
                  },
                  icon: const Icon(Icons.delete),
                  label: Text(l10n.delete),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class StatisticsPage extends StatelessWidget {
  const StatisticsPage({
    super.key,
    required this.loans,
    required this.darkMode,
    required this.onThemeChanged,
    required this.locale,
    required this.onLocaleChanged,
  });

  final List<LabLoan> loans;
  final bool darkMode;
  final ValueChanged<bool> onThemeChanged;
  final Locale locale;
  final ValueChanged<Locale> onLocaleChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final borrowed = loans.where((loan) => !loan.isReturned).length;
    final returned = loans.where((loan) => loan.isReturned).length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    Text(
                      '$borrowed',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    Text(l10n.borrowed),
                  ],
                ),
                Column(
                  children: [
                    Text(
                      '$returned',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    Text(l10n.returned),
                  ],
                ),
              ],
            ),
          ),
        ),
        Card(
          child: SwitchListTile(
            title: Text(l10n.darkMode),
            value: darkMode,
            onChanged: onThemeChanged,
            secondary: const Icon(Icons.brightness_6),
          ),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.language),
            title: const Text('Language'),
            trailing: DropdownButton<Locale>(
              value: locale,
              items: const [
                DropdownMenuItem(value: Locale('en'), child: Text('English')),
                DropdownMenuItem(value: Locale('id'), child: Text('Indonesia')),
              ],
              onChanged: (value) {
                if (value != null) onLocaleChanged(value);
              },
            ),
          ),
        ),
        const Card(
          child: ListTile(
            leading: CircleAvatar(child: Icon(Icons.person)),
            title: Text('Lucas Gabriel Mahatan'),
            subtitle: Text('NIM $_nim'),
          ),
        ),
      ],
    );
  }
}
