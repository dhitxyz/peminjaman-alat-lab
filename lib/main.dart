import 'package:flutter/material.dart';

import 'pages/alat/alat_page.dart';
import 'pages/dashboard/dashboard_page.dart';
import 'pages/peminjam/peminjam_page.dart';
import 'pages/peminjaman/peminjaman_page.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.hariIni});

  final DateTime? hariIni;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Peminjaman Alat Lab',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: MainNavigationPage(hariIni: hariIni),
    );
  }
}

/// Shell navigasi utama dengan 4 tab Material 3 NavigationBar.
/// Merender ulang halaman aktif setiap kali tab dipilih/dibuka kembali agar data selalu segar.
class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key, this.hariIni});

  final DateTime? hariIni;

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  int _selectedIndex = 0;
  int _tabRefreshToken = 0;

  Widget _buildActivePage() {
    final pageKey = ValueKey<String>('tab_${_selectedIndex}_$_tabRefreshToken');
    switch (_selectedIndex) {
      case 0:
        return DashboardPage(key: pageKey, hariIni: widget.hariIni);
      case 1:
        return AlatPage(key: pageKey);
      case 2:
        return PeminjamPage(key: pageKey);
      case 3:
        return PeminjamanPage(key: pageKey, hariIni: widget.hariIni);
      default:
        return DashboardPage(key: pageKey, hariIni: widget.hariIni);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildActivePage(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (int index) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          setState(() {
            _selectedIndex = index;
            _tabRefreshToken++;
          });
        },
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.biotech_outlined),
            selectedIcon: Icon(Icons.biotech),
            label: 'Alat',
          ),
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people),
            label: 'Peminjam',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_outlined),
            selectedIcon: Icon(Icons.assignment),
            label: 'Peminjaman',
          ),
        ],
      ),
    );
  }
}
