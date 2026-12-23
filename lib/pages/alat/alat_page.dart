import 'package:flutter/material.dart';

import '../../database/alat_dao.dart';
import '../../models/alat.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/form_section_card.dart';
import '../../widgets/search_filter_bar.dart';
import 'form_alat_page.dart';

/// Halaman Daftar Alat Laboratorium.
class AlatPage extends StatefulWidget {
  const AlatPage({
    super.key,
    this.dao = const AlatDao(),
    this.showFloatingActionButton = true,
  });

  final AlatDao dao;
  final bool showFloatingActionButton;

  @override
  State<AlatPage> createState() => _AlatPageState();
}

class _AlatPageState extends State<AlatPage> {
  final TextEditingController _searchController = TextEditingController();

  List<Alat> _daftarAlat = const <Alat>[];
  String _keyword = '';
  String _filterKondisi = 'Semua';
  String _filterStok = 'Semua';
  String _filterKategori = 'Semua';
  bool _isLoading = true;
  bool _isDeleting = false;
  String? _errorMessage;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _loadAlat();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadAlat({bool showLoading = true}) async {
    final currentRequestId = ++_requestId;
    final activeKeyword = _keyword.trim();

    if (showLoading) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    } else if (_errorMessage != null) {
      setState(() {
        _errorMessage = null;
      });
    }

    try {
      final items = await widget.dao.getAllAlat(
        keyword: activeKeyword.isEmpty ? null : activeKeyword,
      );
      if (!mounted || currentRequestId != _requestId) return;
      setState(() {
        _daftarAlat = items;
        _isLoading = false;
        _errorMessage = null;
      });
    } catch (error) {
      if (!mounted || currentRequestId != _requestId) return;
      setState(() {
        _isLoading = false;
        _errorMessage = _formatErrorMessage(error);
      });
    }
  }

  void _handleSearchChanged(String value) {
    setState(() {
      _keyword = value;
    });
    _loadAlat(showLoading: false);
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _keyword = '';
    });
    _loadAlat(showLoading: false);
  }

  bool get _hasActiveFilter =>
      _filterKondisi != 'Semua' ||
      _filterStok != 'Semua' ||
      _filterKategori != 'Semua';

  List<String> get _daftarKategori {
    final kategoriSet = <String>{
      for (final alat in _daftarAlat)
        if (alat.kategori.trim().isNotEmpty) alat.kategori.trim(),
    };
    final sorted = kategoriSet.toList()..sort();
    return <String>['Semua', ...sorted];
  }

  List<Alat> get _filteredAlat {
    final list = _daftarAlat.where((Alat alat) {
      if (_filterKondisi != 'Semua' && alat.kondisi != _filterKondisi) {
        return false;
      }
      if (_filterStok == 'Tersedia' && alat.stok <= 0) return false;
      if (_filterStok == 'Kosong' && alat.stok > 0) return false;
      if (_filterKategori != 'Semua' &&
          alat.kategori.trim() != _filterKategori) {
        return false;
      }
      return true;
    }).toList();

    list.sort((Alat a, Alat b) {
      final aRusak = a.kondisi == 'Rusak' ? 1 : 0;
      final bRusak = b.kondisi == 'Rusak' ? 1 : 0;
      if (aRusak != bRusak) return aRusak.compareTo(bRusak);

      final stokCompare = b.stok.compareTo(a.stok);
      if (stokCompare != 0) return stokCompare;

      return a.nama.toLowerCase().compareTo(b.nama.toLowerCase());
    });

    return list;
  }

  void _resetAllFilters() {
    _searchController.clear();
    setState(() {
      _keyword = '';
      _filterKondisi = 'Semua';
      _filterStok = 'Semua';
      _filterKategori = 'Semua';
    });
    _loadAlat(showLoading: false);
  }

  Future<void> _showFilterSheet() {
    final kategoriOptions = _daftarKategori;
    var tempKondisi = _filterKondisi;
    var tempStok = _filterStok;
    var tempKategori = kategoriOptions.contains(_filterKategori)
        ? _filterKategori
        : 'Semua';

    return showFilterOverlaySheet(
      context: context,
      title: 'Filter Alat',
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text('Kondisi', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <String>['Semua', 'Baik', 'Rusak']
                      .map(
                        (String option) => ChoiceChip(
                          label: Text(option),
                          selected: tempKondisi == option,
                          onSelected: (_) =>
                              setModalState(() => tempKondisi = option),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 16),
                Text('Stok', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <String>['Semua', 'Tersedia', 'Kosong']
                      .map(
                        (String option) => ChoiceChip(
                          label: Text(option),
                          selected: tempStok == option,
                          onSelected: (_) =>
                              setModalState(() => tempStok = option),
                        ),
                      )
                      .toList(),
                ),
                if (kategoriOptions.length > 1) ...<Widget>[
                  const SizedBox(height: 16),
                  Text(
                    'Kategori',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: kategoriOptions
                        .map(
                          (String option) => ChoiceChip(
                            label: Text(option),
                            selected: tempKategori == option,
                            onSelected: (_) =>
                                setModalState(() => tempKategori = option),
                          ),
                        )
                        .toList(),
                  ),
                ],
                const SizedBox(height: 20),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        onPressed: () {
                          setState(() {
                            _filterKondisi = 'Semua';
                            _filterStok = 'Semua';
                            _filterKategori = 'Semua';
                          });
                          Navigator.of(sheetContext).pop();
                        },
                        child: const Text('Reset'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        onPressed: () {
                          setState(() {
                            _filterKondisi = tempKondisi;
                            _filterStok = tempStok;
                            _filterKategori = tempKategori;
                          });
                          Navigator.of(sheetContext).pop();
                        },
                        child: const Text('Terapkan'),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  String _formatErrorMessage(Object error) {
    if (error is StateError && error.message.trim().isNotEmpty) {
      return error.message;
    }
    return 'Data alat tidak dapat dimuat saat ini. Silakan coba lagi.';
  }

  Future<void> _handleTambahAlat() async {
    final saved = await Navigator.of(context)
        .push<bool>(createFormSheetRoute<bool>(FormAlatPage(dao: widget.dao)));
    if (!mounted || saved != true) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Alat berhasil ditambahkan.')),
      );
    await _loadAlat(showLoading: false);
  }

  Future<void> _handleEditAlat(Alat alat) async {
    final saved = await Navigator.of(context).push<bool>(
      createFormSheetRoute<bool>(FormAlatPage(alat: alat, dao: widget.dao)),
    );
    if (!mounted || saved != true) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Data alat berhasil diperbarui.')),
      );
    await _loadAlat(showLoading: false);
  }

  Future<void> _handleDeleteAlat(Alat alat) async {
    final id = alat.id;
    if (id == null || _isDeleting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          scrollable: true,
          title: const Text('Hapus Alat?'),
          content: Text(
            'Apakah Anda yakin ingin menghapus "${alat.nama}" (${alat.kode})? '
            'Tindakan ini tidak dapat dibatalkan.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.dangerColor,
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    setState(() {
      _isDeleting = true;
    });

    try {
      final dipakai = await widget.dao.isAlatDipakai(id);
      if (dipakai) {
        throw StateError(
          'Alat "${alat.nama}" tidak dapat dihapus karena sudah digunakan dalam riwayat peminjaman.',
        );
      }

      await widget.dao.deleteAlat(id);
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Alat "${alat.nama}" berhasil dihapus.')),
        );
      await _loadAlat(showLoading: false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
      });
      final message = error is StateError && error.message.trim().isNotEmpty
          ? error.message
          : 'Gagal menghapus data alat. Silakan coba lagi.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: AppTheme.dangerColor,
          ),
        );
    }
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(AppTheme.pagePadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              CircularProgressIndicator(),
              SizedBox(height: AppTheme.spacingMd),
              Text('Memuat data alat...'),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return EmptyState.error(
        title: 'Gagal memuat data alat',
        message: _errorMessage,
        actionLabel: 'Coba Lagi',
        onAction: _loadAlat,
      );
    }

    final filteredAlat = _filteredAlat;
    final activeKeyword = _keyword.trim();

    if (filteredAlat.isEmpty) {
      if (activeKeyword.isNotEmpty || _hasActiveFilter) {
        return EmptyState(
          icon: Icons.search_off_outlined,
          title: 'Alat tidak ditemukan',
          message: activeKeyword.isNotEmpty
              ? 'Tidak ada alat yang cocok dengan "$activeKeyword" dan filter aktif.'
              : 'Tidak ada alat yang sesuai dengan filter yang dipilih.',
          actionLabel: 'Reset Filter',
          onAction: _resetAllFilters,
        );
      }

      return EmptyState(
        icon: Icons.biotech_outlined,
        title: 'Belum ada data alat',
        message: 'Tambahkan alat laboratorium agar dapat dikelola dan digunakan dalam peminjaman.',
        actionLabel: 'Tambah Alat',
        onAction: _handleTambahAlat,
      );
    }

    return RefreshIndicator(
      onRefresh: () => _loadAlat(showLoading: false),
      child: GridView.builder(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppTheme.pagePadding,
          AppTheme.spacingSm,
          AppTheme.pagePadding,
          96,
        ),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: AppTheme.spacingMd,
          crossAxisSpacing: AppTheme.spacingMd,
          mainAxisExtent: 192,
        ),
        itemCount: filteredAlat.length,
        itemBuilder: (BuildContext context, int index) {
          final alat = filteredAlat[index];
          return _AlatCard(
            alat: alat,
            onTap: (Offset tapPosition) =>
                _showAlatContextMenu(tapPosition, alat),
          );
        },
      ),
    );
  }

  Future<void> _showAlatContextMenu(Offset tapPosition, Alat alat) async {
    final overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (overlay == null) return;

    final anchorRect = Rect.fromLTWH(tapPosition.dx, tapPosition.dy, 1, 1);

    final action = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(anchorRect, Offset.zero & overlay.size),
      popUpAnimationStyle: AnimationStyle.noAnimation,
      color: AppTheme.surfaceColor,
      surfaceTintColor: Colors.transparent,
      elevation: 1,
      shadowColor: const Color(0x140F172A),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      items: <PopupMenuEntry<String>>[
        const PopupMenuItem<String>(
          value: 'edit',
          height: 44,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.edit_outlined, size: 18, color: AppTheme.primaryColor),
              SizedBox(width: 10),
              Text(
                'Ubah Alat',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textColor,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem<String>(
          value: 'delete',
          enabled: !_isDeleting,
          height: 44,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.delete_outline, size: 18, color: AppTheme.dangerColor),
              SizedBox(width: 10),
              Text(
                'Hapus Alat',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.dangerColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    if (!mounted || action == null) return;
    if (action == 'edit') {
      await _handleEditAlat(alat);
    } else if (action == 'delete') {
      await _handleDeleteAlat(alat);
    }
  }

  Widget _buildSearchBar() {
    return SearchFilterBar(
      controller: _searchController,
      hintText: 'Cari nama atau kode alat...',
      hasQuery: _keyword.isNotEmpty,
      hasActiveFilter: _hasActiveFilter,
      onChanged: _handleSearchChanged,
      onClear: _clearSearch,
      onFilterTap: _showFilterSheet,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Alat')),
      body: Column(
        children: <Widget>[
          _buildSearchBar(),
          Expanded(child: _buildBody()),
        ],
      ),
      floatingActionButton: widget.showFloatingActionButton
          ? FloatingActionButton.extended(
              onPressed: _handleTambahAlat,
              icon: const Icon(Icons.add),
              label: const Text('Tambah Alat'),
            )
          : null,
    );
  }
}

class _AlatCard extends StatelessWidget {
  const _AlatCard({required this.alat, required this.onTap});

  final Alat alat;
  final ValueChanged<Offset> onTap;

  ({IconData icon, Color tint, Color fg}) _visualForKategori(String kategori) {
    final normalized = kategori.trim().toLowerCase();
    if (normalized.contains('optik')) {
      return (
        icon: Icons.biotech_rounded,
        tint: const Color(0xFFEFF6FF),
        fg: AppTheme.primaryColor,
      );
    }
    if (normalized.contains('elektron')) {
      return (
        icon: Icons.electrical_services_rounded,
        tint: const Color(0xFFECFEFF),
        fg: const Color(0xFF0891B2),
      );
    }
    if (normalized.contains('kimia')) {
      return (
        icon: Icons.science_rounded,
        tint: const Color(0xFFECFDF5),
        fg: const Color(0xFF059669),
      );
    }
    if (normalized.contains('mekan')) {
      return (
        icon: Icons.precision_manufacturing_rounded,
        tint: const Color(0xFFFFFBEB),
        fg: const Color(0xFFD97706),
      );
    }
    if (normalized.contains('komputer')) {
      return (
        icon: Icons.memory_rounded,
        tint: const Color(0xFFF5F3FF),
        fg: const Color(0xFF7C3AED),
      );
    }
    if (normalized.contains('ukur')) {
      return (
        icon: Icons.straighten_rounded,
        tint: const Color(0xFFFDF2F8),
        fg: const Color(0xFFDB2777),
      );
    }
    return (
      icon: Icons.inventory_2_rounded,
      tint: const Color(0xFFF1F5F9),
      fg: const Color(0xFF475569),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isStokKosong = alat.stok == 0;
    final visual = _visualForKategori(alat.kategori);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTapUp: (TapUpDetails details) => onTap(details.globalPosition),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              SizedBox(
                height: 102,
                width: double.infinity,
                child: Container(
                  decoration: BoxDecoration(
                    color: visual.tint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Stack(
                    children: <Widget>[
                      Center(
                        child: Icon(visual.icon, size: 40, color: visual.fg),
                      ),
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            alat.kode,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 11,
                              color: AppTheme.accentColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: alat.kondisi == 'Rusak'
                                ? AppTheme.dangerBackground
                                : AppTheme.successBackground,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            alat.kondisi,
                            maxLines: 1,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 11,
                              color: alat.kondisi == 'Rusak'
                                  ? AppTheme.dangerColor
                                  : AppTheme.successColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                alat.nama,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 14.5,
                  height: 1.2,
                ),
              ),
              const Spacer(),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      alat.kategori,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isStokKosong ? 'Stok Kosong' : 'Stok ${alat.stok}',
                    maxLines: 1,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: isStokKosong
                          ? AppTheme.neutralColor
                          : AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
