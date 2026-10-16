import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

// File ini dibuat oleh `flutterfire configure` (konfigurasi Firebase praktikum sebelumnya).
import 'firebase_options.dart';

// ===== Ketentuan berdasarkan data mahasiswa =====
// Nama : Lucas Gabriel Mahatan -> inisial nama depan = L
// NIM  : 20240801012           -> dua angka terakhir = 12, digit terakhir 2 (genap)
//                                 -> Kode Barang berupa bilangan bulat (int)
const String inisialNama = 'L';
const String duaAngkaTerakhirNim = '12';
const int minDigitKode = 6;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stok Barang',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo)),
      home: const StokBarangPage(),
    );
  }
}

class StokBarangPage extends StatefulWidget {
  const StokBarangPage({super.key});

  @override
  State<StokBarangPage> createState() => _StokBarangPageState();
}

class _StokBarangPageState extends State<StokBarangPage> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _tglMasukController = TextEditingController();
  final _tglKeluarController = TextEditingController();
  final _kodeController = TextEditingController();
  final _stokController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _namaController.dispose();
    _tglMasukController.dispose();
    _tglKeluarController.dispose();
    _kodeController.dispose();
    _stokController.dispose();
    super.dispose();
  }

  // ===== Validator =====
  String? _validateWajib(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label wajib diisi';
    }
    return null;
  }

  // Nama barang wajib diisi dan diawali inisial nama depan mahasiswa.
  String? _validateNama(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Nama barang wajib diisi';
    if (!text.toUpperCase().startsWith(inisialNama)) {
      return 'Nama barang harus diawali inisial nama depan ($inisialNama)';
    }
    return null;
  }

  // Kode barang: bilangan bulat (NIM genap), minimal 6 angka,
  // dan diakhiri dua angka terakhir NIM.
  String? _validateKode(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Kode barang wajib diisi';
    if (!RegExp(r'^\d+$').hasMatch(text)) {
      return 'Kode barang harus berupa bilangan bulat (hanya angka)';
    }
    if (text.length < minDigitKode) {
      return 'Kode barang minimal $minDigitKode angka';
    }
    if (!text.endsWith(duaAngkaTerakhirNim)) {
      return 'Kode barang harus diakhiri $duaAngkaTerakhirNim (dua angka terakhir NIM)';
    }
    return null;
  }

  String? _validateStok(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Jumlah stok wajib diisi';
    final stok = int.tryParse(text);
    if (stok == null) return 'Jumlah stok harus berupa bilangan bulat';
    if (stok < 0) return 'Jumlah stok tidak boleh negatif';
    return null;
  }

  void _tampilkanPesan(String pesan, Color warna) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(pesan), backgroundColor: warna),
    );
  }

  // ===== Simpan ke Firestore =====
  Future<void> _simpanBarang() async {
    if (!_formKey.currentState!.validate()) return;

    // Konversi String -> int (tryParse agar tidak melempar FormatException)
    final kode = int.tryParse(_kodeController.text.trim());
    final stok = int.tryParse(_stokController.text.trim());
    if (kode == null || stok == null) {
      _tampilkanPesan(
        'Kode barang dan jumlah stok harus berupa bilangan bulat',
        Colors.red,
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await FirebaseFirestore.instance.collection('stok_barang').add({
        'nama_barang': _namaController.text.trim(), // String
        'tanggal_masuk': _tglMasukController.text.trim(), // String
        'tanggal_keluar': _tglKeluarController.text.trim(), // String
        'kode_barang': kode, // int
        'jumlah_stok': stok, // int
        'waktu': FieldValue.serverTimestamp(), // Timestamp dari server
      });

      if (!mounted) return;
      _namaController.clear();
      _tglMasukController.clear();
      _tglKeluarController.clear();
      _kodeController.clear();
      _stokController.clear();
      _formKey.currentState?.reset();
      _tampilkanPesan('Data barang berhasil disimpan', Colors.green);
    } catch (e) {
      if (!mounted) return;
      _tampilkanPesan('Gagal menyimpan data: $e', Colors.red);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pencatatan Stok Barang')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _namaController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Barang',
                      hintText: 'contoh: L Laptop',
                      border: OutlineInputBorder(),
                    ),
                    validator: _validateNama,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _tglMasukController,
                    decoration: const InputDecoration(
                      labelText: 'Tanggal Masuk Barang',
                      hintText: 'contoh: 16-10-2026',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => _validateWajib(v, 'Tanggal masuk barang'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _tglKeluarController,
                    decoration: const InputDecoration(
                      labelText: 'Tanggal Keluar Barang',
                      hintText: 'contoh: 20-10-2026',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => _validateWajib(v, 'Tanggal keluar barang'),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _kodeController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Kode Barang',
                      hintText: 'min. 6 angka, diakhiri 12',
                      border: OutlineInputBorder(),
                    ),
                    validator: _validateKode,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _stokController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Jumlah Stok',
                      border: OutlineInputBorder(),
                    ),
                    validator: _validateStok,
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isSaving ? null : _simpanBarang,
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Simpan Barang'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}