import 'package:flutter/material.dart';

import '../../database/peminjam_dao.dart';
import '../../models/peminjam.dart';
import '../../theme/app_theme.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/form_section_card.dart';
import '../../widgets/search_filter_bar.dart';
import 'form_peminjam_page.dart';

/// Halaman Daftar Peminjam Laboratorium.
class PeminjamPage extends StatefulWidget {
  const PeminjamPage({
    super.key,
    this.dao = const PeminjamDao(),
    this.showFloatingActionButton = true,
  });

  final PeminjamDao dao;
  final bool showFloatingActionButton;

  @override
  State<PeminjamPage> createState() => _PeminjamPageState();
}

class _PeminjamPageState extends State<PeminjamPage> {
  final TextEditingController _searchController = TextEditingController();

  List<Peminjam> _daftarPeminjam = const <Peminjam>[];
  String _keyword = '';
  String _filterProdi = 'Semua';
  bool _isLoading = true;
  bool _isDeleting = false;
  String? _errorMessage;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _loadPeminjam();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPeminjam({bool showLoading = true}) async {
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
      final items = await widget.dao.getAllPeminjam(
        keyword: activeKeyword.isEmpty ? null : activeKeyword,
      );
      if (!mounted || currentRequestId != _requestId) return;
      setState(() {
        _daftarPeminjam = items;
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
    _loadPeminjam(showLoading: false);
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _keyword = '';
    });
    _loadPeminjam(showLoading: false);
  }

  bool get _hasActiveFilter => _filterProdi != 'Semua';

  List<String> get _daftarProdi {
    final prodiSet = <String>{
      for (final peminjam in _daftarPeminjam)
        if (peminjam.prodi.trim().isNotEmpty) peminjam.prodi.trim(),
    };
    final sorted = prodiSet.toList()..sort();
    return <String>['Semua', ...sorted];
  }

  List<Peminjam> get _filteredPeminjam {
    if (_filterProdi == 'Semua') return _daftarPeminjam;
    return _daftarPeminjam
        .where((Peminjam p) => p.prodi.trim() == _filterProdi)
        .toList();
  }

  void _resetAllFilters() {
    _searchController.clear();
    setState(() {
      _keyword = '';
      _filterProdi = 'Semua';
    });
    _loadPeminjam(showLoading: false);
  }

  Future<void> _showFilterSheet() {
    final prodiOptions = _daftarProdi;
    var tempProdi = prodiOptions.contains(_filterProdi)
        ? _filterProdi
        : 'Semua';

    return showFilterOverlaySheet(
      context: context,
      title: 'Filter Peminjam',
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'Program Studi',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: prodiOptions
                      .map(
                        (String option) => ChoiceChip(
                          label: Text(option),
                          selected: tempProdi == option,
                          onSelected: (_) =>
                              setModalState(() => tempProdi = option),
                        ),
                      )
                      .toList(),
                ),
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
                            _filterProdi = 'Semua';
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
                            _filterProdi = tempProdi;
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
    return 'Data peminjam tidak dapat dimuat saat ini. Silakan coba lagi.';
  }

  Future<void> _handleTambahPeminjam() async {
    final saved = await Navigator.of(
      context,
    ).push<bool>(createFormSheetRoute<bool>(FormPeminjamPage(dao: widget.dao)));
    if (!mounted || saved != true) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Peminjam berhasil ditambahkan.')),
      );
    await _loadPeminjam(showLoading: false);
  }

  Future<void> _handleEditPeminjam(Peminjam peminjam) async {
    final saved = await Navigator.of(context).push<bool>(
      createFormSheetRoute<bool>(
        FormPeminjamPage(peminjam: peminjam, dao: widget.dao),
      ),
    );
    if (!mounted || saved != true) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(content: Text('Data peminjam berhasil diperbarui.')),
      );
    await _loadPeminjam(showLoading: false);
  }

  Future<void> _handleDeletePeminjam(Peminjam peminjam) async {
    final id = peminjam.id;
    if (id == null || _isDeleting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          scrollable: true,
          title: const Text('Hapus Peminjam?'),
          content: Text(
            'Apakah Anda yakin ingin menghapus "${peminjam.nama}" '
            '(NIM: ${peminjam.nim})? Tindakan ini tidak dapat dibatalkan.',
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
      final punyaRiwayat = await widget.dao.isPeminjamPunyaRiwayat(id);
      if (punyaRiwayat) {
        throw StateError(
          'Peminjam "${peminjam.nama}" tidak dapat dihapus karena sudah memiliki riwayat peminjaman.',
        );
      }

      await widget.dao.deletePeminjam(id);
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Peminjam "${peminjam.nama}" berhasil dihapus.'),
          ),
        );
      await _loadPeminjam(showLoading: false);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isDeleting = false;
      });
      final message = error is StateError && error.message.trim().isNotEmpty
          ? error.message
          : 'Gagal menghapus data peminjam. Silakan coba lagi.';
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
              Text('Memuat data peminjam...'),
            ],
          ),
        ),
      );
    }

    if (_errorMessage != null) {
      return EmptyState.error(
        title: 'Gagal memuat data peminjam',
        message: _errorMessage,
        actionLabel: 'Coba Lagi',
        onAction: _loadPeminjam,
      );
    }

    final filteredPeminjam = _filteredPeminjam;
    final activeKeyword = _keyword.trim();

    if (filteredPeminjam.isEmpty) {
      if (activeKeyword.isNotEmpty || _hasActiveFilter) {
        return EmptyState(
          icon: Icons.search_off_outlined,
          title: 'Peminjam tidak ditemukan',
          message: activeKeyword.isNotEmpty
              ? 'Tidak ada peminjam yang cocok dengan "$activeKeyword" dan filter aktif.'
              : 'Tidak ada peminjam untuk program studi "$_filterProdi".',
          actionLabel: 'Reset Filter',
          onAction: _resetAllFilters,
        );
      }

      return EmptyState(
        icon: Icons.people_outline,
        title: 'Belum ada data peminjam',
        message: 'Tambahkan data peminjam laboratorium agar dapat digunakan dalam transaksi peminjaman.',
        actionLabel: 'Tambah Peminjam',
        onAction: _handleTambahPeminjam,
      );
    }

    final groupedByProdi = <String, List<Peminjam>>{};
    for (final peminjam in filteredPeminjam) {
      final key = peminjam.prodi.trim().isEmpty
          ? 'Lainnya'
          : peminjam.prodi.trim();
      groupedByProdi.putIfAbsent(key, () => <Peminjam>[]).add(peminjam);
    }
    final sortedProdi = groupedByProdi.keys.toList()
      ..sort(
        (String a, String b) => a.toLowerCase().compareTo(b.toLowerCase()),
      );

    final listChildren = <Widget>[];
    for (var g = 0; g < sortedProdi.length; g++) {
      final group = groupedByProdi[sortedProdi[g]]!;
      listChildren.add(
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              for (var i = 0; i < group.length; i++) ...<Widget>[
                _PeminjamRow(
                  peminjam: group[i],
                  onTap: (Offset tapPosition) =>
                      _showPeminjamContextMenu(tapPosition, group[i]),
                ),
                if (i < group.length - 1)
                  const Divider(
                    height: 1,
                    indent: 72,
                    endIndent: 16,
                    color: AppTheme.borderColor,
                  ),
              ],
            ],
          ),
        ),
      );
      if (g < sortedProdi.length - 1) {
        listChildren.add(
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8, vertical: 14),
            child: Divider(height: 1, color: Color(0xFFE2E8F0)),
          ),
        );
      }
    }

    return RefreshIndicator(
      onRefresh: () => _loadPeminjam(showLoading: false),
      child: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppTheme.pagePadding,
          AppTheme.spacingSm,
          AppTheme.pagePadding,
          96,
        ),
        children: listChildren,
      ),
    );
  }

  Future<void> _showPeminjamContextMenu(
    Offset tapPosition,
    Peminjam peminjam,
  ) async {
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
                'Ubah Peminjam',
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
                'Hapus Peminjam',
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
      await _handleEditPeminjam(peminjam);
    } else if (action == 'delete') {
      await _handleDeletePeminjam(peminjam);
    }
  }

  Widget _buildSearchBar() {
    return SearchFilterBar(
      controller: _searchController,
      hintText: 'Cari nama atau NIM peminjam...',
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
      appBar: AppBar(title: const Text('Daftar Peminjam')),
      body: Column(
        children: <Widget>[
          _buildSearchBar(),
          Expanded(child: _buildBody()),
        ],
      ),
      floatingActionButton: widget.showFloatingActionButton
          ? FloatingActionButton.extended(
              onPressed: _handleTambahPeminjam,
              icon: const Icon(Icons.person_add_outlined),
              label: const Text('Tambah Peminjam'),
            )
          : null,
    );
  }
}

class _PeminjamRow extends StatelessWidget {
  const _PeminjamRow({required this.peminjam, required this.onTap});

  final Peminjam peminjam;
  final ValueChanged<Offset> onTap;

  static const List<({Color bg, Color fg})> _avatarPalette =
      <({Color bg, Color fg})>[
        (bg: Color(0xFFEFF6FF), fg: AppTheme.primaryColor),
        (bg: Color(0xFFECFDF5), fg: Color(0xFF059669)),
        (bg: Color(0xFFF5F3FF), fg: Color(0xFF7C3AED)),
        (bg: Color(0xFFFFFBEB), fg: Color(0xFFD97706)),
        (bg: Color(0xFFFDF2F8), fg: Color(0xFFDB2777)),
      ];

  static const Set<String> _ignoredPrefixes = <String>{'i', 'ni'};

  String get _initials {
    final parts = peminjam.nama
        .trim()
        .split(RegExp(r'\s+'))
        .where((String s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';

    final meaningful =
        parts.length > 2 && _ignoredPrefixes.contains(parts.first.toLowerCase())
        ? parts.sublist(1)
        : parts;

    if (meaningful.length == 1) {
      return meaningful.first.substring(0, 1).toUpperCase();
    }
    return '${meaningful.first[0]}${meaningful.last[0]}'.toUpperCase();
  }

  ({Color bg, Color fg}) get _avatarColors {
    final index = peminjam.nim.hashCode.abs() % _avatarPalette.length;
    return _avatarPalette[index];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = _avatarColors;

    return InkWell(
      onTapUp: (TapUpDetails details) => onTap(details.globalPosition),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: <Widget>[
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colors.bg,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                _initials,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: colors.fg,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          peminjam.nama,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 15,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        flex: 0,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 140),
                          child: Text(
                            peminjam.prodi,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 12.5,
                              color: const Color(0xFF475569),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          peminjam.nim,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        peminjam.noHp,
                        maxLines: 1,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
