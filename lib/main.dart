import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'pages/alat/alat_page.dart';
import 'pages/alat/form_alat_page.dart';
import 'pages/dashboard/dashboard_page.dart';
import 'pages/peminjam/form_peminjam_page.dart';
import 'pages/peminjam/peminjam_page.dart';
import 'pages/peminjaman/form_peminjaman_page.dart';
import 'pages/peminjaman/peminjaman_page.dart';
import 'theme/app_theme.dart';
import 'widgets/form_section_card.dart';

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

/// Shell navigasi utama dengan 4 tab ikon dan tombol (+) docked di tengah
/// yang menganimasikan ruang bar bawah secara halus khusus pada halaman CRUD.
class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key, this.hariIni});

  final DateTime? hariIni;

  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  int _selectedIndex = 0;
  int _tabRefreshToken = 0;
  bool _isNavigatingAction = false;

  bool get _showCenterAddButton => _selectedIndex != 0;

  String get _centerActionTooltip {
    switch (_selectedIndex) {
      case 1:
        return 'Tambah Alat';
      case 2:
        return 'Tambah Peminjam';
      case 3:
        return 'Tambah Peminjaman';
      default:
        return 'Tambah Data';
    }
  }

  Widget _buildActivePage() {
    final pageKey = ValueKey<String>('tab_${_selectedIndex}_$_tabRefreshToken');
    switch (_selectedIndex) {
      case 0:
        return DashboardPage(key: pageKey, hariIni: widget.hariIni);
      case 1:
        return AlatPage(key: pageKey, showFloatingActionButton: false);
      case 2:
        return PeminjamPage(key: pageKey, showFloatingActionButton: false);
      case 3:
        return PeminjamanPage(
          key: pageKey,
          hariIni: widget.hariIni,
          showFloatingActionButton: false,
        );
      default:
        return DashboardPage(key: pageKey, hariIni: widget.hariIni);
    }
  }

  void _selectTab(int index) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() {
      _selectedIndex = index;
      _tabRefreshToken++;
    });
  }

  Future<void> _openFormPage({
    required Widget page,
    required String successMessage,
  }) async {
    final saved = await Navigator.of(context)
        .push<bool>(createFormSheetRoute<bool>(page));
    if (!mounted || saved != true) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(successMessage)));
    setState(() {
      _tabRefreshToken++;
    });
  }

  Future<void> _handleCenterAddPressed() async {
    if (!_showCenterAddButton || _isNavigatingAction) return;
    _isNavigatingAction = true;
    try {
      switch (_selectedIndex) {
        case 1:
          await _openFormPage(
            page: const FormAlatPage(),
            successMessage: 'Alat berhasil ditambahkan.',
          );
        case 2:
          await _openFormPage(
            page: const FormPeminjamPage(),
            successMessage: 'Peminjam berhasil ditambahkan.',
          );
        case 3:
          await _openFormPage(
            page: FormPeminjamanPage(hariIni: widget.hariIni),
            successMessage: 'Transaksi peminjaman berhasil disimpan.',
          );
        default:
          return;
      }
    } finally {
      _isNavigatingAction = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildActivePage(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: IgnorePointer(
        ignoring: !_showCenterAddButton,
        child: AnimatedScale(
          scale: _showCenterAddButton ? 1.0 : 0.0,
          duration: const Duration(milliseconds: 260),
          curve: _showCenterAddButton ? Curves.easeOutBack : Curves.easeInCubic,
          child: AnimatedOpacity(
            opacity: _showCenterAddButton ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            child: FloatingActionButton(
              key: const Key('nav_center_add_button'),
              onPressed: _handleCenterAddPressed,
              tooltip: _centerActionTooltip,
              shape: const CircleBorder(),
              elevation: 0,
              focusElevation: 0,
              hoverElevation: 0,
              highlightElevation: 0,
              child: const Icon(CupertinoIcons.plus, size: 26),
            ),
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppTheme.surfaceColor,
          border: Border(
            top: BorderSide(color: AppTheme.borderColor, width: 1),
          ),
        ),
        child: BottomAppBar(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          color: AppTheme.surfaceColor,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          child: Row(
            children: <Widget>[
              Expanded(
                child: _BottomNavIconItem(
                  label: 'Dashboard',
                  icon: CupertinoIcons.square_grid_2x2,
                  selectedIcon: CupertinoIcons.square_grid_2x2_fill,
                  selected: _selectedIndex == 0,
                  onTap: () => _selectTab(0),
                ),
              ),
              Expanded(
                child: _BottomNavIconItem(
                  label: 'Alat',
                  icon: CupertinoIcons.lab_flask,
                  selectedIcon: CupertinoIcons.lab_flask_solid,
                  selected: _selectedIndex == 1,
                  onTap: () => _selectTab(1),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutCubic,
                width: _showCenterAddButton ? 74 : 0,
              ),
              Expanded(
                child: _BottomNavIconItem(
                  label: 'Peminjam',
                  icon: CupertinoIcons.person_2,
                  selectedIcon: CupertinoIcons.person_2_fill,
                  selected: _selectedIndex == 2,
                  onTap: () => _selectTab(2),
                ),
              ),
              Expanded(
                child: _BottomNavIconItem(
                  label: 'Peminjaman',
                  icon: CupertinoIcons.doc_text,
                  selectedIcon: CupertinoIcons.doc_text_fill,
                  selected: _selectedIndex == 3,
                  onTap: () => _selectTab(3),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavIconItem extends StatelessWidget {
  const _BottomNavIconItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 48,
            child: Center(
              child: Icon(
                selected ? selectedIcon : icon,
                color: selected
                    ? AppTheme.primaryColor
                    : AppTheme.secondaryTextColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
