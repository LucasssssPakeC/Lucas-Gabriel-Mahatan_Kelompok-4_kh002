import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import 'l10n/app_localizations.dart';
import 'lab_loan.dart';

const _nim = '20240801012';
const _nimSuffix = '012';
const _campusLatitude = -6.1754;
const _campusLongitude = 106.8272;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    await Firebase.initializeApp();
  }
  runApp(const MyApp(enableFirebase: !kIsWeb));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, this.enableFirebase = false});

  final bool enableFirebase;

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
        enableFirebase: widget.enableFirebase,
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
    this.enableFirebase = false,
    required this.themeMode,
    required this.onThemeChanged,
    required this.locale,
    required this.onLocaleChanged,
  });

  final bool enableFirebase;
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

  CollectionReference get _loansCollection =>
      FirebaseFirestore.instance.collection('lab_loans');

  @override
  void initState() {
    super.initState();
    _loadLoans();
  }

  LabLoan _loanFromMap(Map<String, dynamic> data) {
    final normalized = <String, dynamic>{
      ...data,
      'title': data['equipmentName'] ?? data['title'] ?? '',
      'equipmentName': data['equipmentName'] ?? data['title'] ?? '',
    };
    return LabLoan.fromJson(normalized);
  }

  Future<void> _saveLoanToFirestore(LabLoan loan) async {
    if (!widget.enableFirebase) return;
    await _loansCollection.doc(loan.id.toString()).set(loan.toJson());
  }

  Future<void> _saveAllLoansToFirestore(List<LabLoan> items) async {
    if (!widget.enableFirebase) return;
    for (final loan in items) {
      await _loansCollection.doc(loan.id.toString()).set(loan.toJson());
    }
  }

  Future<void> _loadLoans() async {
    setState(() => _loading = true);
    try {
      if (widget.enableFirebase) {
        final snapshot = await _loansCollection.get();
        if (snapshot.docs.isNotEmpty) {
          setState(() {
            _loans = snapshot.docs
                .map((doc) => _loanFromMap(doc.data() as Map<String, dynamic>))
                .toList();
          });
        }
      }
      if (_loans.isEmpty) {
        await _fetchLoans();
      }
    } catch (_) {
      if (_loans.isEmpty) {
        await _fetchLoans();
      }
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
        final fetched = json
            .take(5)
            .map((item) => LabLoan.fromJson(item as Map<String, dynamic>))
            .toList();
        setState(() => _loans = fetched);
        await _saveAllLoansToFirestore(fetched);
      }
    } catch (_) {
      const fallback = [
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
      setState(() => _loans = List<LabLoan>.from(fallback));
      await _saveAllLoansToFirestore(fallback);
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
    try {
      await http
          .post(
            Uri.parse('https://jsonplaceholder.typicode.com/albums'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 12));
    } catch (_) {}

    final loan = LabLoan(
      id: DateTime.now().millisecondsSinceEpoch,
      equipmentName: equipmentName,
      borrowerName: borrowerName,
      isReturned: false,
      latitude: latitude,
      longitude: longitude,
    );

    await _saveLoanToFirestore(loan);
    if (!mounted) return;
    setState(() {
      _loans.insert(0, loan);
      _loading = false;
    });
  }

  Future<void> _deleteLoan(LabLoan loan) async {
    try {
      await http
          .delete(
            Uri.parse('https://jsonplaceholder.typicode.com/albums/${loan.id}'),
          )
          .timeout(const Duration(seconds: 8));
    } catch (_) {}
    if (widget.enableFirebase) {
      await _loansCollection.doc(loan.id.toString()).delete();
    }
    if (!mounted) return;
    setState(() => _loans.removeWhere((item) => item.id == loan.id));
  }

  Future<void> _updateStatus(LabLoan loan) async {
    final updated = loan.copyWith(isReturned: !loan.isReturned);
    setState(() {
      final index = _loans.indexWhere((item) => item.id == loan.id);
      if (index >= 0) {
        _loans[index] = updated;
      }
    });
    await _saveLoanToFirestore(updated);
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
          onDelete: () => _deleteLoan(loan),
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
        onBorrowTap: () => setState(() => _selectedIndex = 2),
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
    required this.onBorrowTap,
    required this.onDelete,
    required this.onOpenDetail,
    required this.onRefresh,
  });

  final List<LabLoan> loans;
  final bool loading;
  final VoidCallback onBorrowTap;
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
            onPressed: onBorrowTap,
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
  }) onSubmit;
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
                    _equipmentController.clear();
                    _borrowerController.clear();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Loan submitted & synced to Firebase'),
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
    if (loans.isEmpty) {
      return const Center(child: Text('No loans'));
    }
    return ListView.builder(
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

class LoanDetailPage extends StatefulWidget {
  const LoanDetailPage({
    super.key,
    required this.loan,
    required this.onStatusChanged,
    required this.onDelete,
  });

  final LabLoan loan;
  final Future<void> Function() onStatusChanged;
  final Future<void> Function() onDelete;

  @override
  State<LoanDetailPage> createState() => _LoanDetailPageState();
}

class _LoanDetailPageState extends State<LoanDetailPage> {
  late bool _isReturned;

  @override
  void initState() {
    super.initState();
    _isReturned = widget.loan.isReturned;
  }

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
                  widget.loan.equipmentName,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text('${l10n.borrowerName}: ${widget.loan.borrowerName}'),
                Text(
                  '${l10n.location}: ${widget.loan.latitude}, ${widget.loan.longitude}',
                ),
                Text(
                  '${l10n.loanStatus}: ${_isReturned ? l10n.returned : l10n.borrowed}',
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () async {
                    await widget.onStatusChanged();
                    if (!context.mounted) return;
                    setState(() => _isReturned = !_isReturned);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Status updated')),
                    );
                  },
                  child: Text(_isReturned ? l10n.borrowed : l10n.returned),
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: () async {
                    await widget.onDelete();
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