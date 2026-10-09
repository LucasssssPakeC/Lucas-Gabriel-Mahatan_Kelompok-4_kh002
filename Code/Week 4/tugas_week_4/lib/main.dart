import 'package:flutter/material.dart';
import 'theme/app_theme.dart';
import 'widgets/app_button.dart';

// ===== PERHITUNGAN UKURAN BERDASARKAN NIM =====
// NIM: 20240801012 -> digit terakhir d = 2
//
// | Properti           | Perhitungan  | Hasil |
// | ------------------ | ------------ | ----- |
// | Padding card       | 16 + 2       | 18 px |
// | Rounded card       | 8 + 2        | 10 px |
// | Tinggi tombol      | 40 + 2       | 42 px |
// | Rounded tombol     | 4 + 2        | 6 px  |
// | Ukuran avatar      | 40 + (2 × 2) | 44 px |
// | Jarak nama dan NIM | 8 + 2        | 10 px |

const int d = 2;
const double cardPadding = 16.0 + d; // 18
const double cardRadius = 8.0 + d; // 10
const double buttonHeight = 40.0 + d; // 42
const double buttonRadius = 4.0 + d; // 6
const double avatarSize = 40.0 + 2 * d; // 44
const double nameNimGap = 8.0 + d; // 10

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Personal Profile Card',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      home: const ProfilePage(),
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil Saya')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Card(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(cardRadius),
            ),
            child: Padding(
              padding: const EdgeInsets.all(cardPadding),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  SizedBox(
                    width: avatarSize,
                    height: avatarSize,
                    child: const CircleAvatar(
                      radius: avatarSize / 2,
                      child: Icon(Icons.person),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text('Lucas Gabriel Mahatan'),
                  const SizedBox(height: nameNimGap),
                  const Text('NIM: 20240801012'),
                  const SizedBox(height: 16),
                  const Text('Program Studi: Informatika'), 
                  const SizedBox(height: 16),
                  const Text(
                    'Sedang belajar pembuatan aplikasi mobile menggunakan Flutter.', 
                  ),
                  const SizedBox(height: 24),
                  const AppButton(
                    label: 'Kunjungi GitHub Saya',
                    icon: Icons.code,
                    url: 'https://github.com/LucasssssPakeC', 
                    height: buttonHeight,
                    borderRadius: buttonRadius,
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